package com.homestandlive.app.data

import android.app.Application
import android.content.Context
import androidx.lifecycle.AndroidViewModel
import androidx.lifecycle.viewModelScope
import com.homestandlive.app.model.Conference
import com.homestandlive.app.model.Conferences
import com.homestandlive.app.model.Doubleheader
import com.homestandlive.app.model.Edition
import com.homestandlive.app.model.Game
import com.homestandlive.app.model.GameStatus
import com.homestandlive.app.model.NewsItem
import com.homestandlive.app.model.PostseasonEvent
import com.homestandlive.app.model.School
import com.homestandlive.app.model.Sport
import com.homestandlive.app.model.Spotlight
import com.homestandlive.app.model.StandingsTable
import kotlinx.coroutines.Job
import kotlinx.coroutines.async
import kotlinx.coroutines.awaitAll
import kotlinx.coroutines.coroutineScope
import kotlinx.coroutines.delay
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.launch
import java.time.Instant

/** Everything the screens show for the selected conference. Starts with
 *  that conference's sample data, then refreshes from its website. */
data class AppState(
    val conference: Conference = Conferences.frontier,
    val games: List<Game> = SampleData.allGames,
    val news: List<NewsItem> = SampleData.news,
    val standings: List<StandingsTable> = SampleData.standings,
    val schools: List<School> = SampleData.schools,
    val usingLiveData: Boolean = false,
    val lastRefreshed: Instant? = null,
    val refreshing: Boolean = false,
) {
    val liveGames get() = games.filter { it.status == GameStatus.LIVE }
    val upcoming get() = games.filter { it.status == GameStatus.UPCOMING }.sortedBy { it.date }
    val recentFinals get() = games.filter { it.status == GameStatus.FINISHED }.sortedByDescending { it.date }
    val replays get() = recentFinals.filter { it.isWatchable }
    val postseasonEvents: List<PostseasonEvent> get() = Spotlight.postseasonEvents(games)

    fun featured(favorites: Set<String>) = Spotlight.featured(games, favorites = favorites)
    fun current(game: Game) = games.firstOrNull { it.id == game.id } ?: game
    fun game(id: String) = games.firstOrNull { it.id == id }
    fun doubleheader(game: Game) = Doubleheader.pair(game, games)

    companion object {
        /** A conference's starting state: its member schools (real names and
         *  colors, which the feed mapper builds on), plus sample games only
         *  if the edition allows them. */
        fun initial(conference: Conference): AppState {
            val set = SampleData.forConference(conference)
            return if (Edition.SAMPLE_GAMES) AppState(conference, set.games, set.news, set.standings, set.schools)
            else AppState(conference, emptyList(), emptyList(), emptyList(), set.schools)
        }
    }
}

/** Port of AppModel (DataService.swift) as a ViewModel. */
class AppModel(app: Application) : AndroidViewModel(app) {
    private val prefs = app.getSharedPreferences("homestand", Context.MODE_PRIVATE)

    private val _state = MutableStateFlow(AppState.initial(Edition.conference(prefs.getString(LAST_CONFERENCE, null))))
    val state: StateFlow<AppState> = _state.asStateFlow()

    val favorites = FavoritesStore(app)
    val conferenceFavorites = FavoritesStore(app, key = "favoriteConferences")

    private var loop: Job? = null

    init { startRefreshing() }

    /** Switch conferences: sample data at once, then that conference's live feeds. */
    fun select(conference: Conference) {
        prefs.edit().putString(LAST_CONFERENCE, conference.id).apply()
        if (conference.id == _state.value.conference.id) return
        _state.value = AppState.initial(conference)
        startRefreshing()
    }

    /** Every 90 s while a game is live, every 10 minutes otherwise (as on Apple). */
    private fun startRefreshing() {
        loop?.cancel()
        loop = viewModelScope.launch {
            while (true) {
                refresh()
                delay(if (_state.value.liveGames.isEmpty()) 600_000L else 90_000L)
            }
        }
    }

    fun refreshNow() {
        viewModelScope.launch { refresh() }
    }

    suspend fun refresh() {
        val conference = _state.value.conference
        if (_state.value.refreshing) return
        _state.update { it.copy(refreshing = true) }
        try {
            coroutineScope {
                val newsFetch = async { FCSportsAPI.fetchNews(conference) }

                FCSportsAPI.fetchCalendar(conference)?.let { feed ->
                    val mapped = FeedMapper.mapCatalog(feed, _state.value.schools, conference = conference)
                    // An empty schedule is real news (off-season) unless sample
                    // games are standing in, which it shouldn't wipe out.
                    if (mapped.games.isNotEmpty() || !Edition.SAMPLE_GAMES) {
                        update(conference) { it.copy(schools = mapped.schools, games = mapped.games, usingLiveData = true) }
                        refreshStandings(conference)
                    }
                }

                FCSportsAPI.fetchStreamMap()?.let { map -> update(conference) { it.copy(games = map.apply(it.games)) } }

                refreshLiveScores(conference)

                newsFetch.await()?.takeIf { it.isNotEmpty() }?.let { items -> update(conference) { it.copy(news = items) } }
            }
        } finally {
            // Stamped even when a fetch threw, so the screens move on from
            // "Loading…" to "Couldn't reach …".
            _state.update {
                if (it.conference.id == conference.id) it.copy(refreshing = false, lastRefreshed = Instant.now())
                else it.copy(refreshing = false)
            }
        }
    }

    /** Applies a change only if the user hasn't switched conferences meanwhile. */
    private fun update(conference: Conference, change: (AppState) -> AppState) {
        _state.update { if (it.conference.id == conference.id) change(it) else it }
    }

    /** Real score + clock for in-progress games from SIDEARM Stats. */
    private suspend fun refreshLiveScores(conference: Conference) = coroutineScope {
        val candidates = _state.value.games.filter { it.status == GameStatus.LIVE && it.hasLiveStats }
        if (candidates.isEmpty()) return@coroutineScope
        val results = candidates.map { g -> async { g.id to SidearmLiveStats.fetch(g) } }.awaitAll()
            .mapNotNull { (id, s) -> s?.let { id to it } }.toMap()
        if (results.isEmpty()) return@coroutineScope
        update(conference) { st -> st.copy(games = st.games.map { g -> results[g.id]?.apply(g) ?: g }) }
    }

    /** Every sport the conference keeps standings for (spring sports show last
     *  season's final table), in-season sports first. */
    private suspend fun refreshStandings(conference: Conference) = coroutineScope {
        val now = Instant.now()
        val order = conference.standingsSports.sortedByDescending { it.prominence * it.seasonPhase(now).weight }
        val tables = order.map { sport ->
            async {
                FCSportsAPI.fetchStandingsHTML(conference, sport)?.let { StandingsParser.parse(it, sport, _state.value.schools, conference) }
            }
        }.awaitAll().filterNotNull()
        if (tables.isEmpty()) return@coroutineScope
        // Carry national ranks from the standings onto scoreboard rows.
        val ranks = mutableMapOf<String, Int>()
        for (t in tables) for (r in t.rows) r.rank?.let { ranks["${t.sport}|${r.school.id}"] = it }
        update(conference) { st ->
            st.copy(
                standings = tables,
                games = st.games.map { g ->
                    g.copy(
                        home = g.home.copy(rank = ranks["${g.sport}|${g.home.school.id}"] ?: g.home.rank),
                        away = g.away.copy(rank = ranks["${g.sport}|${g.away.school.id}"] ?: g.away.rank),
                    )
                },
            )
        }
    }

    companion object {
        private const val LAST_CONFERENCE = "lastConference"
    }
}

/** A saved set of ids on this device: favorite schools ("My Teams") or
 *  favorite conferences (the launch wheel). */
class FavoritesStore(context: Context, private val key: String = "favorites") {
    private val prefs = context.getSharedPreferences("homestand", Context.MODE_PRIVATE)
    private val _ids = MutableStateFlow(prefs.getStringSet(key, emptySet()).orEmpty().toSet())
    val ids: StateFlow<Set<String>> = _ids.asStateFlow()

    fun toggle(school: School) = toggle(school.id)

    fun toggle(id: String) {
        _ids.update { if (id in it) it - id else it + id }
        prefs.edit().putStringSet(key, _ids.value).apply()
    }

    companion object {
        /** Favorites first, then by date (rows and the scoreboard). */
        fun prioritized(games: List<Game>, ids: Set<String>): List<Game> =
            games.sortedWith(compareByDescending<Game> { involves(it, ids) }.thenBy { it.date })

        fun involves(game: Game, ids: Set<String>) = ids.any { game.involves(it) }
    }
}
