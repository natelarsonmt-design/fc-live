package com.homestandlive.app.data

import android.app.Application
import android.content.Context
import androidx.lifecycle.AndroidViewModel
import androidx.lifecycle.viewModelScope
import com.homestandlive.app.model.Doubleheader
import com.homestandlive.app.model.Game
import com.homestandlive.app.model.GameStatus
import com.homestandlive.app.model.NewsItem
import com.homestandlive.app.model.PostseasonEvent
import com.homestandlive.app.model.School
import com.homestandlive.app.model.Sport
import com.homestandlive.app.model.Spotlight
import com.homestandlive.app.model.StandingsTable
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

/** Everything the screens show. Starts with sample data, then refreshes
 *  from fcsports.org; sample data stays as the fallback. */
data class AppState(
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
}

/** Port of AppModel (DataService.swift) as a ViewModel. */
class AppModel(app: Application) : AndroidViewModel(app) {
    private val _state = MutableStateFlow(AppState())
    val state: StateFlow<AppState> = _state.asStateFlow()

    val favorites = FavoritesStore(app)

    init {
        // Same cadence as the Apple apps: every 90 s while a game is live,
        // every 10 minutes otherwise.
        viewModelScope.launch {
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
        if (_state.value.refreshing) return
        _state.update { it.copy(refreshing = true) }
        try {
            coroutineScope {
                val newsFetch = async { FCSportsAPI.fetchNews() }

                val feed = FCSportsAPI.fetchCalendar()
                if (feed != null) {
                    val mapped = FeedMapper.mapCatalog(feed, _state.value.schools)
                    if (mapped.games.isNotEmpty()) {
                        _state.update { it.copy(schools = mapped.schools, games = mapped.games, usingLiveData = true) }
                        refreshStandings(mapped.games.map { it.sport }.toSet())
                    }
                }

                FCSportsAPI.fetchStreamMap()?.let { map -> _state.update { it.copy(games = map.apply(it.games)) } }

                refreshLiveScores()

                newsFetch.await()?.takeIf { it.isNotEmpty() }?.let { items -> _state.update { it.copy(news = items) } }
            }
            _state.update { it.copy(lastRefreshed = Instant.now()) }
        } finally {
            _state.update { it.copy(refreshing = false) }
        }
    }

    /** Real score + clock for in-progress games from SIDEARM Stats. */
    private suspend fun refreshLiveScores() = coroutineScope {
        val candidates = _state.value.games.filter { it.status == GameStatus.LIVE && it.hasLiveStats }
        if (candidates.isEmpty()) return@coroutineScope
        val results = candidates.map { g -> async { g.id to SidearmLiveStats.fetch(g) } }.awaitAll()
            .mapNotNull { (id, s) -> s?.let { id to it } }.toMap()
        if (results.isEmpty()) return@coroutineScope
        _state.update { st -> st.copy(games = st.games.map { g -> results[g.id]?.apply(g) ?: g }) }
    }

    private suspend fun refreshStandings(sports: Set<Sport>) {
        val tables = Sport.entries.filter { it in sports }.mapNotNull { sport ->
            val html = FCSportsAPI.fetchStandingsHTML(sport) ?: return@mapNotNull null
            StandingsParser.parse(html, sport, _state.value.schools)
        }
        if (tables.isEmpty()) return
        // Carry national ranks from the standings onto scoreboard rows.
        val ranks = mutableMapOf<String, Int>()
        for (t in tables) for (r in t.rows) r.rank?.let { ranks["${t.sport}|${r.school.id}"] = it }
        _state.update { st ->
            st.copy(
                standings = tables,
                games = st.games.map { g ->
                    g.copy(
                        home = g.home.copy(rank = ranks["${g.sport}|${g.home.school.id}"]),
                        away = g.away.copy(rank = ranks["${g.sport}|${g.away.school.id}"]),
                    )
                },
            )
        }
    }
}

/** "My Teams": favorite schools, saved on this device only. */
class FavoritesStore(context: Context) {
    private val prefs = context.getSharedPreferences("homestand", Context.MODE_PRIVATE)
    private val _ids = MutableStateFlow(prefs.getStringSet(KEY, emptySet()).orEmpty().toSet())
    val ids: StateFlow<Set<String>> = _ids.asStateFlow()

    fun toggle(school: School) {
        _ids.update { if (school.id in it) it - school.id else it + school.id }
        prefs.edit().putStringSet(KEY, _ids.value).apply()
    }

    companion object {
        private const val KEY = "favorites"

        /** Favorites first, then by date (rows and the scoreboard). */
        fun prioritized(games: List<Game>, ids: Set<String>): List<Game> =
            games.sortedWith(compareByDescending<Game> { involves(it, ids) }.thenBy { it.date })

        fun involves(game: Game, ids: Set<String>) = game.home.school.id in ids || game.away.school.id in ids
    }
}
