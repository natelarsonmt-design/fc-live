package com.homestandlive.app.model

import java.time.Duration
import java.time.Instant
import java.time.ZoneId

// Kotlin port of Shared/Models.swift. Keep the two in step: the iPhone,
// Apple TV and Android apps rank and label games the same way.

val MOUNTAIN: ZoneId = ZoneId.of("America/Denver")

// MARK: - Sports

enum class Sport(val title: String, val calendarPath: String?) {
    FOOTBALL("Football", "football"),
    MENS_BASKETBALL("Men's Basketball", "mbball"),
    WOMENS_BASKETBALL("Women's Basketball", "wbball"),
    VOLLEYBALL("Volleyball", "wvball"),
    BEACH_VOLLEYBALL("Beach Volleyball", "wbvball"),
    MENS_SOCCER("Men's Soccer", "msoc"),
    WOMENS_SOCCER("Women's Soccer", "wsoc"),
    BASEBALL("Baseball", "baseball"),
    SOFTBALL("Softball", "softball"),
    WRESTLING("Wrestling", "wrestling"),
    WOMENS_WRESTLING("Women's Wrestling", "wwr"),
    MENS_GOLF("Men's Golf", "mgolf"),
    WOMENS_GOLF("Women's Golf", "wgolf"),
    MENS_CROSS_COUNTRY("Men's Cross Country", "mcross"),
    WOMENS_CROSS_COUNTRY("Women's Cross Country", "wcross"),
    /** Cascade lists men's and women's cross country as one sport. */
    CROSS_COUNTRY("Cross Country", "cross"),
    MENS_INDOOR_TRACK("Men's Indoor Track", "mitrack"),
    WOMENS_INDOOR_TRACK("Women's Indoor Track", "witrack"),
    MENS_OUTDOOR_TRACK("Men's Outdoor Track", "mtrack"),
    WOMENS_OUTDOOR_TRACK("Women's Outdoor Track", "wtrack"),
    /** Cascade lists all of track & field as one sport. */
    TRACK_AND_FIELD("Track & Field", "track");

    /** Scored as a field of teams at a meet (place of N), not head to head:
     *  golf, cross country, track & field. */
    val isMeetSport: Boolean
        get() = when (this) {
            MENS_GOLF, WOMENS_GOLF, MENS_CROSS_COUNTRY, WOMENS_CROSS_COUNTRY, CROSS_COUNTRY,
            MENS_INDOOR_TRACK, WOMENS_INDOOR_TRACK, MENS_OUTDOOR_TRACK, WOMENS_OUTDOOR_TRACK, TRACK_AND_FIELD -> true
            else -> false
        }

    /** Baseline audience pull: football is the conference's marquee sport. */
    val prominence: Double
        get() = when (this) {
            FOOTBALL -> 100.0
            MENS_BASKETBALL, WOMENS_BASKETBALL -> 70.0
            VOLLEYBALL -> 55.0
            MENS_SOCCER, WOMENS_SOCCER -> 50.0
            BASEBALL, SOFTBALL -> 45.0
            WRESTLING -> 40.0
            WOMENS_WRESTLING, BEACH_VOLLEYBALL -> 35.0
            else -> 30.0
        }

    private data class Window(val from: Int, val to: Int, val phase: SeasonPhase)

    /** Approximate NAIA calendar windows as month*100+day. */
    private val phaseWindows: List<Window>
        get() = when (this) {
            FOOTBALL -> listOf(
                Window(801, 824, SeasonPhase.EARLY), Window(825, 1031, SeasonPhase.REGULAR),
                Window(1101, 1120, SeasonPhase.STRETCH), Window(1121, 1221, SeasonPhase.POSTSEASON),
            )
            VOLLEYBALL -> listOf(
                Window(815, 910, SeasonPhase.EARLY), Window(911, 1031, SeasonPhase.REGULAR),
                Window(1101, 1125, SeasonPhase.STRETCH), Window(1126, 1210, SeasonPhase.POSTSEASON),
            )
            MENS_SOCCER, WOMENS_SOCCER -> listOf(
                Window(820, 910, SeasonPhase.EARLY), Window(911, 1025, SeasonPhase.REGULAR),
                Window(1026, 1112, SeasonPhase.STRETCH), Window(1113, 1210, SeasonPhase.POSTSEASON),
            )
            MENS_BASKETBALL, WOMENS_BASKETBALL -> listOf(
                Window(1025, 1130, SeasonPhase.EARLY), Window(1201, 131, SeasonPhase.REGULAR),
                Window(201, 225, SeasonPhase.STRETCH), Window(226, 325, SeasonPhase.POSTSEASON),
            )
            BASEBALL, SOFTBALL -> listOf(
                Window(201, 228, SeasonPhase.EARLY), Window(301, 420, SeasonPhase.REGULAR),
                Window(421, 510, SeasonPhase.STRETCH), Window(511, 610, SeasonPhase.POSTSEASON),
            )
            BEACH_VOLLEYBALL -> listOf(
                Window(301, 315, SeasonPhase.EARLY), Window(316, 415, SeasonPhase.REGULAR),
                Window(416, 425, SeasonPhase.STRETCH), Window(426, 510, SeasonPhase.POSTSEASON),
            )
            WRESTLING, WOMENS_WRESTLING -> listOf(
                Window(1101, 1130, SeasonPhase.EARLY), Window(1201, 131, SeasonPhase.REGULAR),
                Window(201, 220, SeasonPhase.STRETCH), Window(221, 315, SeasonPhase.POSTSEASON),
            )
            MENS_CROSS_COUNTRY, WOMENS_CROSS_COUNTRY, CROSS_COUNTRY -> listOf(
                Window(825, 920, SeasonPhase.EARLY), Window(921, 1025, SeasonPhase.REGULAR),
                Window(1026, 1105, SeasonPhase.STRETCH), Window(1106, 1122, SeasonPhase.POSTSEASON),
            )
            MENS_INDOOR_TRACK, WOMENS_INDOOR_TRACK -> listOf(
                Window(1201, 1231, SeasonPhase.EARLY), Window(101, 215, SeasonPhase.REGULAR),
                Window(216, 225, SeasonPhase.STRETCH), Window(226, 310, SeasonPhase.POSTSEASON),
            )
            MENS_OUTDOOR_TRACK, WOMENS_OUTDOOR_TRACK -> listOf(
                Window(301, 325, SeasonPhase.EARLY), Window(326, 420, SeasonPhase.REGULAR),
                Window(421, 510, SeasonPhase.STRETCH), Window(511, 531, SeasonPhase.POSTSEASON),
            )
            TRACK_AND_FIELD -> listOf(
                Window(1201, 131, SeasonPhase.EARLY), Window(201, 420, SeasonPhase.REGULAR),
                Window(421, 510, SeasonPhase.STRETCH), Window(511, 531, SeasonPhase.POSTSEASON),
            )
            MENS_GOLF, WOMENS_GOLF -> listOf(
                Window(825, 1031, SeasonPhase.REGULAR), Window(301, 430, SeasonPhase.REGULAR),
                Window(501, 525, SeasonPhase.POSTSEASON),
            )
            else -> emptyList()
        }

    fun seasonPhase(on: Instant): SeasonPhase {
        val d = on.atZone(MOUNTAIN)
        val today = d.monthValue * 100 + d.dayOfMonth
        val windows = phaseWindows
        if (windows.isEmpty()) return SeasonPhase.REGULAR
        for (w in windows) {
            val inside = if (w.from <= w.to) today in w.from..w.to else (today >= w.from || today <= w.to)
            if (inside) return w.phase
        }
        return SeasonPhase.OFF
    }

    /** The sport that shares a doubleheader with this one, if any. */
    val doubleheaderPartner: Sport?
        get() = when (this) {
            MENS_BASKETBALL -> WOMENS_BASKETBALL
            WOMENS_BASKETBALL -> MENS_BASKETBALL
            else -> null
        }

    companion object {
        /** The sport for a SIDEARM shortname ("wrestling", "mcross", ...),
         *  including the shortnames some conference sites use instead. */
        fun fromPath(path: String?): Sport? {
            val p = path?.lowercase() ?: return null
            return entries.firstOrNull { it.calendarPath == p } ?: ALIASES[p]
        }

        /** Other shortnames NAIA conference sites use for these sports (Sun:
         *  "fb", "vball"; River States: "wbb", "wvb"; KCAC: "mwres", …).
         *  Same as Swift's Sport.aliases. */
        val ALIASES: Map<String, Sport> by lazy {
            mapOf(
                "fb" to FOOTBALL, "wbb" to WOMENS_BASKETBALL, "vball" to VOLLEYBALL, "wvb" to VOLLEYBALL,
                "beachvolleyball" to BEACH_VOLLEYBALL, "mwres" to WRESTLING, "mwrestling" to WRESTLING,
                "wwrestling" to WOMENS_WRESTLING, "wwrest" to WOMENS_WRESTLING,
                "mitrackfield" to MENS_INDOOR_TRACK, "witrackfield" to WOMENS_INDOOR_TRACK,
            )
        }
    }
}

enum class SeasonPhase(val weight: Double) {
    OFF(0.4), EARLY(0.85), REGULAR(1.0), STRETCH(1.15), POSTSEASON(1.3)
}

// MARK: - Schools

data class School(
    val id: String,
    val name: String,
    val nickname: String,
    val abbreviation: String,
    val colorHex: String,
    val secondaryHex: String,
    val youtubeChannel: String? = null,
    val logoPath: String? = null,
)

// MARK: - Games

enum class GameStatus { UPCOMING, LIVE, FINISHED }

data class GameTeamSide(
    val school: School,
    val score: Int? = null,
    val record: String? = null,
    val rank: Int? = null,
)

/** One team's line at a meet: "3rd of 11 Teams", or null before results. */
data class MeetEntry(val school: School, val result: String? = null)

data class Game(
    val id: String,
    val sport: Sport,
    val home: GameTeamSide,
    val away: GameTeamSide,
    val date: Instant,
    val status: GameStatus,
    val period: String? = null,
    val venue: String? = null,
    val videoURL: String? = null,
    val hlsURL: String? = null,
    val statsURL: String? = null,
    val isConference: Boolean = true,
    val liveStatsURL: String? = null,
    val postseason: String? = null,
    val isExhibition: Boolean = false,
    /** Meet name for golf, cross country, track and wrestling tournaments (a
     *  field of teams, not a matchup); null for head-to-head games. */
    val meet: String? = null,
    /** Conference teams at the meet, best finish first. */
    val entries: List<MeetEntry> = emptyList(),
    /** Listed by day, without a start time. */
    val allDay: Boolean = false,
) {
    val isMeet get() = meet != null
    val hasLiveStats get() = liveStatsURL != null
    val isPostseason get() = postseason != null
    val title get() = meet ?: "${away.school.abbreviation} at ${home.school.abbreviation}"
    val longTitle get() = meet ?: "${away.school.name} at ${home.school.name}"
    val isWatchable get() = videoURL != null || hlsURL != null
    val showsScores get() = status != GameStatus.UPCOMING

    fun involves(schoolId: String) =
        home.school.id == schoolId || away.school.id == schoolId || entries.any { it.school.id == schoolId }

    fun isWinner(side: GameTeamSide): Boolean {
        val a = away.score ?: return false
        val h = home.score ?: return false
        if (status != GameStatus.FINISHED || a == h) return false
        return side == (if (a > h) away else home)
    }

    /** True when `other` is the other half of this game's doubleheader:
     *  partner sport, same home school (same gym), same opponent, same day. */
    fun isDoubleheaderPartner(other: Game, zone: ZoneId = ZoneId.systemDefault()): Boolean {
        val partner = sport.doubleheaderPartner ?: return false
        if (other.id == id || other.sport != partner) return false
        if (other.home.school.id != home.school.id || other.away.school.id != away.school.id) return false
        return date.atZone(zone).toLocalDate() == other.date.atZone(zone).toLocalDate()
    }
}

// MARK: - News

data class NewsItem(
    val id: String,
    val headline: String,
    val sport: Sport?,
    val date: Instant,
    val summary: String,
    val link: String? = null,
)

// MARK: - Standings

data class StandingRow(
    val school: School,
    val division: String,
    val conferenceRecord: String,
    val overallRecord: String,
    val rank: Int? = null,
    val clinched: Boolean = false,
)

data class StandingsTable(
    val sport: Sport,
    val season: String,
    val rows: List<StandingRow>,
) {
    val id get() = "${sport.title}-$season"
    val divisions: List<String> get() = rows.map { it.division }.distinct()
}

data class StatLine(val label: String, val away: String, val home: String)

data class PostseasonEvent(val name: String, val games: List<Game>)

// MARK: - Spotlight (what Home features)

/** Ranks games for the Home hero and row order, ESPN-style: playoff games
 *  and the sport that's peaking this time of year lead, live games jump
 *  up, and nearer games beat ones further out. */
object Spotlight {
    private val upcomingWindow: Duration = Duration.ofDays(10)
    private val finalsWindow: Duration = Duration.ofDays(3)

    fun score(game: Game, now: Instant = Instant.now(), favorites: Set<String> = emptySet()): Double? {
        val hours = Duration.between(now, game.date).seconds / 3600.0
        var s = game.sport.prominence * game.sport.seasonPhase(now).weight

        when (game.status) {
            GameStatus.LIVE -> s += 220
            GameStatus.UPCOMING -> {
                if (hours * 3600 > upcomingWindow.seconds) return null
                s -= maxOf(hours, 0.0) * 1.2
            }
            GameStatus.FINISHED -> {
                if (-hours * 3600 > finalsWindow.seconds) return null
                s -= 80 + maxOf(-hours, 0.0) * 1.5
            }
        }

        if (game.isPostseason) s += 300
        if (game.isExhibition) s -= 40
        // A regular-season meet has no matchup or video to lead Home with.
        if (game.isMeet && !game.isPostseason) s -= 45
        if (game.isConference) s += 20
        for (rank in listOfNotNull(game.home.rank, game.away.rank)) {
            if (rank <= 25) s += (26 - rank).toDouble()
        }
        if (favorites.any { game.involves(it) }) s += 120
        return s
    }

    fun ranked(games: List<Game>, now: Instant = Instant.now(), favorites: Set<String> = emptySet()): List<Game> =
        games.mapNotNull { g -> score(g, now, favorites)?.let { g to it } }
            .sortedWith(compareByDescending<Pair<Game, Double>> { it.second }.thenBy { it.first.date })
            .map { it.first }

    fun featured(games: List<Game>, now: Instant = Instant.now(), favorites: Set<String> = emptySet()): Game? =
        ranked(games, now, favorites).firstOrNull()
            ?: games.firstOrNull { it.status == GameStatus.LIVE }
            ?: games.filter { it.status == GameStatus.UPCOMING }.minByOrNull { it.date }
            ?: games.filter { it.status == GameStatus.FINISHED }.maxByOrNull { it.date }

    /** One row per postseason event with something live, ahead, or just
     *  decided: live first, then upcoming by date, then results newest first. */
    fun postseasonEvents(games: List<Game>, now: Instant = Instant.now()): List<PostseasonEvent> {
        val window = games.filter { g ->
            if (!g.isPostseason) return@filter false
            val delta = Duration.between(now, g.date).seconds
            delta >= -10 * 86400 && delta <= 21 * 86400
        }
        fun order(g: Game) = when (g.status) { GameStatus.LIVE -> 0; GameStatus.UPCOMING -> 1; else -> 2 }
        return window.groupBy { it.postseason ?: "Postseason" }
            .filter { (_, gs) ->
                gs.any { it.status != GameStatus.FINISHED } ||
                    gs.any { Duration.between(it.date, now).seconds < 4 * 86400 }
            }
            .map { (name, gs) ->
                PostseasonEvent(name, gs.sortedWith { a, b ->
                    val oa = order(a); val ob = order(b)
                    when {
                        oa != ob -> oa.compareTo(ob)
                        oa == 2 -> b.date.compareTo(a.date)
                        else -> a.date.compareTo(b.date)
                    }
                })
            }
            .sortedByDescending { e -> e.games.mapNotNull { score(it, now) }.maxOrNull() ?: Double.NEGATIVE_INFINITY }
    }

    /** Sports in the order the scoreboard should offer them. */
    fun sportOrder(games: List<Game>, now: Instant = Instant.now()): List<Sport> {
        val sports = games.map { it.sport }.toSet()
        val inPlayoffs = games.filter { it.isPostseason && it.status != GameStatus.FINISHED }.map { it.sport }.toSet()
        return sports.sortedWith(
            compareByDescending<Sport> { it in inPlayoffs }
                .thenByDescending { it.prominence * it.seasonPhase(now).weight }
                .thenBy { it.title }
        )
    }
}

// MARK: - Doubleheaders

object Doubleheader {
    /** Both games of `game`'s doubleheader in tip-off order (women's first on
     *  a tie), or null when it is a single game. */
    fun pair(game: Game, games: List<Game>, zone: ZoneId = ZoneId.systemDefault()): List<Game>? {
        val other = games.firstOrNull { game.isDoubleheaderPartner(it, zone) } ?: return null
        val mine = games.firstOrNull { it.id == game.id } ?: game
        return listOf(mine, other).sortedWith(
            compareBy<Game> { it.date }.thenBy { if (it.sport == Sport.WOMENS_BASKETBALL) 0 else 1 }
        )
    }
}
