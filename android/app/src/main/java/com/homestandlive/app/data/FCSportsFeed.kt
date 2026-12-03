package com.homestandlive.app.data

import com.homestandlive.app.model.Game
import com.homestandlive.app.model.GameStatus
import com.homestandlive.app.model.GameTeamSide
import com.homestandlive.app.model.MOUNTAIN
import com.homestandlive.app.model.School
import com.homestandlive.app.model.Sport
import com.homestandlive.app.model.StandingRow
import com.homestandlive.app.model.StandingsTable
import java.net.URI
import java.time.Duration
import java.time.Instant
import java.time.LocalDateTime
import java.time.ZoneOffset
import java.time.format.DateTimeFormatter

// Kotlin port of Shared/FCSportsFeed.swift.
//
// GET https://fcsports.org/services/responsive-calendar.ashx
//     ?start=yyyy-MM-dd&end=yyyy-MM-dd HH:mm:ss&sport_id=0&school_id=0
// returns school-centric game rows: every row is one Frontier school's view
// of a game, so conference matchups appear twice (home + away copies) and
// are deduplicated here.

/** One calendar row, read leniently from the feed's JSON. */
data class FeedGame(
    val id: Int,
    val date: String?,
    val dateUTC: String?,
    val location: String?,
    val locationIndicator: String?,
    val isConference: Boolean?,
    val sportShortname: String?,
    val school: FeedSchool?,
    val opponent: FeedSchool?,
    val teamScore: Int?,
    val opponentScore: Int?,
    val boxscoreURL: String?,
    val videoURL: String?,
    val statsURL: String?,
    val type: String?,
    val tournamentTitle: String?,
)

data class FeedSchool(
    val id: Int?,
    val title: String?,
    val abbreviation: String?,
    val mascot: String?,
    val primaryBackground: String?,
    val youtubeUsername: String?,
    val imageURL: String?,
    val wins: Int?,
    val losses: Int?,
    val ties: Int?,
)

object FeedParser {
    fun parse(text: String): List<FeedGame> {
        val rows = parseJson(text).arr ?: return emptyList()
        return rows.mapNotNull { r ->
            val id = r["id"].int ?: return@mapNotNull null
            FeedGame(
                id = id,
                date = r["date"].str,
                dateUTC = r["date_utc"].str,
                location = r["location"].str,
                locationIndicator = r["location_indicator"].str,
                isConference = r["is_conference"].bool,
                sportShortname = r["sport"]["shortname"].str,
                school = school(r["school"]),
                opponent = school(r["opponent"]),
                teamScore = r["result"]["team_score"].int,
                opponentScore = r["result"]["opponent_score"].int,
                boxscoreURL = r["result"]["boxscore"]["url"].str,
                videoURL = r["media"]["video"]["url"].str,
                statsURL = r["media"]["stats"]["url"].str,
                type = r["type"].str,
                tournamentTitle = r["tournament"]["title"].str,
            )
        }
    }

    private fun school(e: kotlinx.serialization.json.JsonElement?): FeedSchool? {
        if (e.obj == null) return null
        return FeedSchool(
            id = e["id"].int,
            title = e["title"].str,
            abbreviation = e["abbreviation"].str,
            mascot = e["mascot"].str,
            primaryBackground = e["primary_background"].str,
            youtubeUsername = e["youtube_username"].str,
            imageURL = e["image"]["url"].str,
            wins = e["record"]["wins"].int,
            losses = e["record"]["losses"].int,
            ties = e["record"]["ties"].int,
        )
    }
}

object FeedMapper {

    /** fcsports.org school_id → app school id (SampleData). */
    val memberSchoolIDs: Map<Int, String> = mapOf(
        1 to "cofi", 2 to "carroll", 3 to "umw", 4 to "uprov", 6 to "rocky",
        7 to "eou", 8 to "mtech", 9 to "sou", 11 to "msun", 13 to "acu",
        14 to "bell", 15 to "dakst", 16 to "bsc", 17 to "dsu", 18 to "msu",
        19 to "vcsu", 20 to "simpson",
    )

    fun sport(shortname: String?): Sport? = when (shortname) {
        "football" -> Sport.FOOTBALL
        "mbball" -> Sport.MENS_BASKETBALL
        "wbball" -> Sport.WOMENS_BASKETBALL
        "wvball" -> Sport.VOLLEYBALL
        "baseball" -> Sport.BASEBALL
        "softball" -> Sport.SOFTBALL
        else -> null
    }

    /** How long after tipoff a game without a posted score counts as live. */
    fun liveWindow(sport: Sport): Duration = when (sport) {
        Sport.FOOTBALL -> Duration.ofHours(4)
        Sport.BASEBALL, Sport.SOFTBALL -> Duration.ofMinutes(210)
        else -> Duration.ofMinutes(165)
    }

    private val isoLocal = DateTimeFormatter.ofPattern("yyyy-MM-dd'T'HH:mm:ss")

    fun date(row: FeedGame): Instant? {
        row.dateUTC?.let { s ->
            runCatching { return LocalDateTime.parse(s.take(19), isoLocal).toInstant(ZoneOffset.UTC) }
        }
        row.date?.let { s ->
            runCatching { return LocalDateTime.parse(s.take(19), isoLocal).atZone(MOUNTAIN).toInstant() }
        }
        return null
    }

    data class Catalog(val schools: List<School>, val games: List<Game>)

    /** Maps the raw feed into enriched schools + deduplicated games. */
    fun mapCatalog(feed: List<FeedGame>, base: List<School>, now: Instant = Instant.now()): Catalog {
        val byID = base.associateBy { it.id }.toMutableMap()

        // Pass 1: enrich member schools with live colors, logos, records.
        for (row in feed) {
            val fs = row.school ?: continue
            val presto = fs.id ?: continue
            val appID = memberSchoolIDs[presto] ?: "fc$presto"
            var school = byID[appID] ?: School(
                id = appID,
                name = fs.title ?: "School $presto",
                nickname = fs.mascot ?: "",
                abbreviation = fs.abbreviation ?: abbreviation(fs.title ?: "FC"),
                colorHex = "4FA3E3",
                secondaryHex = "FFFFFF",
                youtubeChannel = fs.youtubeUsername?.let { "https://www.youtube.com/@$it/streams" },
            )
            val hex = fs.primaryBackground?.trim('#', ' ')
            if (hex != null && hex.length == 6) school = school.copy(colorHex = hex)
            if (!fs.imageURL.isNullOrEmpty()) school = school.copy(logoPath = fs.imageURL)
            byID[appID] = school
        }

        val schools = base.map { byID[it.id] ?: it }.toMutableList()
        for (school in byID.values) if (schools.none { it.id == school.id }) schools.add(school)
        schools.sortBy { it.name }
        val byPresto = memberSchoolIDs.mapNotNull { (presto, appID) -> byID[appID]?.let { presto to it } }.toMap()

        fun pairKey(row: FeedGame, sport: Sport, date: Instant, presto: Int): String? {
            val opp = row.opponent?.id ?: return null
            if (opp == 0) return null
            return "${sport.name}|${date.epochSecond}|${minOf(presto, opp)}-${maxOf(presto, opp)}"
        }

        // Either school's copy may carry the SIDEARM live-stats link.
        val sidearmLinks = mutableMapOf<String, String>()
        for (row in feed) {
            val link = cleanURL(row.statsURL) ?: continue
            if (!SidearmLiveStats.isSidearmLink(link)) continue
            val sport = sport(row.sportShortname) ?: continue
            val date = date(row) ?: continue
            val presto = row.school?.id ?: continue
            val key = pairKey(row, sport, date, presto) ?: continue
            sidearmLinks.putIfAbsent(key, link)
        }

        // Pass 2: prefer the home school's copy of conference matchups.
        val seen = mutableSetOf<String>()
        val games = mutableListOf<Game>()
        val ordered = feed.sortedBy { if (it.locationIndicator == "H") 0 else 1 }

        for (row in ordered) {
            val sport = sport(row.sportShortname) ?: continue
            val date = date(row) ?: continue
            val fs = row.school ?: continue
            val presto = fs.id ?: continue
            val schoolSide = byPresto[presto] ?: continue

            val key = pairKey(row, sport, date, presto)
            if (key != null && !seen.add(key)) continue

            val oppMember = row.opponent?.id?.let { byPresto[it] }
            val opponent = oppMember ?: run {
                val title = (row.opponent?.title ?: "Opponent").trim()
                School(
                    id = "opp-" + title.lowercase().replace(" ", "-"),
                    name = title,
                    nickname = row.opponent?.mascot ?: "",
                    abbreviation = abbreviation(title),
                    colorHex = "3D4759",
                    secondaryHex = "9EA2A2",
                )
            }

            val schoolScore = row.teamScore
            val oppScore = row.opponentScore
            val status = when {
                schoolScore != null || oppScore != null -> GameStatus.FINISHED
                !date.isAfter(now) && !now.isAfter(date.plus(liveWindow(sport))) -> GameStatus.LIVE
                date.isAfter(now) -> GameStatus.UPCOMING
                else -> continue // long past with no result: canceled or never reported
            }

            val record = if (fs.wins != null && fs.losses != null) {
                if (fs.ties != null && fs.ties > 0) "${fs.wins}-${fs.losses}-${fs.ties}" else "${fs.wins}-${fs.losses}"
            } else null

            val schoolTeam = GameTeamSide(schoolSide, schoolScore, record, null)
            val oppTeam = GameTeamSide(opponent, oppScore, null, null)
            val schoolIsHome = row.locationIndicator == "H"

            val liveStats = cleanURL(row.statsURL)
            val boxscore = cleanURL(row.boxscoreURL)
            val sidearm = key?.let { sidearmLinks[it] }
                ?: liveStats?.takeIf { SidearmLiveStats.isSidearmLink(it) }

            games.add(
                Game(
                    id = "fc-${row.id}",
                    sport = sport,
                    home = if (schoolIsHome) schoolTeam else oppTeam,
                    away = if (schoolIsHome) oppTeam else schoolTeam,
                    date = date,
                    status = status,
                    period = when (status) {
                        GameStatus.LIVE -> "In Progress"
                        GameStatus.FINISHED -> "Final"
                        else -> null
                    },
                    venue = row.location,
                    videoURL = cleanURL(row.videoURL),
                    statsURL = if (status == GameStatus.FINISHED) (boxscore ?: liveStats) else liveStats,
                    isConference = row.isConference ?: false,
                    liveStatsURL = sidearm,
                    postseason = postseasonName(row),
                    isExhibition = row.type == "S",
                )
            )
        }
        games.sortBy { it.date }
        return Catalog(schools, games)
    }

    /** "NAIA Football Championship Series" for postseason rows, else null. */
    fun postseasonName(row: FeedGame): String? {
        val title = row.tournamentTitle?.trim()
        if (row.type != "P" && title.isNullOrEmpty()) return null
        if (title.isNullOrEmpty()) return "Postseason"
        val cleaned = title.replace(Regex("^\\d{4}(-\\d{2,4})?\\s+"), "")
        return cleaned.ifEmpty { title }
    }

    fun abbreviation(title: String): String {
        val words = title.split(" ").filter { it.firstOrNull()?.isLetter() == true }
        if (words.size >= 2) return words.take(4).map { it.first() }.joinToString("").uppercase()
        return title.take(4).uppercase()
    }

    fun cleanURL(raw: String?): String? {
        var s = raw?.trim().orEmpty()
        if (s.isEmpty()) return null
        if (s.startsWith("/")) s = "https://fcsports.org$s"
        val uri = runCatching { URI(s.replace(" ", "%20")) }.getOrNull() ?: return null
        if (uri.scheme?.startsWith("http") != true) return null
        return s
    }
}

// MARK: - Stream map (streams.json in the GitHub repo)
//
// "games" entries (keyed by app game id) override "schools" entries (keyed by
// school id, applied to that school's HOME games). Running apps pick up edits
// on their next refresh: no app update needed.

data class StreamMap(val schools: Map<String, String>, val games: Map<String, String>) {
    fun apply(to: List<Game>): List<Game> = to.map { game ->
        val raw = games[game.id] ?: schools[game.home.school.id]
        if (raw != null && raw.startsWith("http")) game.copy(hlsURL = raw) else game
    }

    companion object {
        fun parse(text: String): StreamMap? {
            val root = parseJson(text).obj ?: return null
            fun section(key: String) = root[key].obj?.mapNotNull { (k, v) -> v.str?.let { k to it } }?.toMap().orEmpty()
            return StreamMap(section("schools"), section("games"))
        }
    }
}

// MARK: - Standings (parsed from standings.aspx HTML tables)

object StandingsParser {
    private val dotAll = setOf(RegexOption.DOT_MATCHES_ALL)

    /** Parses a `sidearm-standings-table` page. The mobile (`hide-on-large`)
     *  cells are School, CONF, OVERALL in that order. */
    fun parse(html: String, sport: Sport, schools: List<School>, fallbackSeason: String = "2026-27"): StandingsTable? {
        val season = Regex("<caption[^>]*>\\s*(\\S+)", dotAll).find(html)?.groupValues?.get(1) ?: fallbackSeason
        val start = html.indexOf("<tbody>")
        if (start < 0) return null
        val end = html.indexOf("</tbody>", start)
        if (end < 0) return null
        val body = html.substring(start + 7, end)

        val rows = mutableListOf<StandingRow>()
        for (chunk in body.split("<tr")) {
            if (!chunk.contains("schedule.aspx")) continue
            val cells = Regex("<td class=\"hide-on-large\"[^>]*>(.*?)</td>", dotAll).findAll(chunk)
                .map { it.groupValues[1] }.toList()
            if (cells.size < 3) continue

            val schoolCell = cells[0]
            val rank = Regex("\\(#(\\d+)\\)").find(schoolCell)?.groupValues?.get(1)?.toIntOrNull()
            var name = stripTags(schoolCell).replace(Regex("\\s*\\(#\\d+\\)"), "")
            val clinched = name.contains("✻") || name.endsWith("*")
            name = name.replace("✻", "").replace("*", "").trim()
            if (name.isEmpty()) continue

            val school = schools.firstOrNull { it.name.equals(name, ignoreCase = true) } ?: School(
                id = "st-" + name.lowercase().replace(" ", "-"),
                name = name,
                nickname = "",
                abbreviation = FeedMapper.abbreviation(name),
                colorHex = "3D4759",
                secondaryHex = "9EA2A2",
            )
            rows.add(StandingRow(school, "", stripTags(cells[1]), stripTags(cells[2]), rank, clinched))
        }
        if (rows.isEmpty()) return null
        return StandingsTable(sport, season, rows)
    }
}

internal fun stripTags(html: String): String =
    html.replace(Regex("<[^>]+>"), " ")
        .replace("&amp;", "&")
        .replace("&#39;", "'")
        .replace("&nbsp;", " ")
        .replace(Regex("\\s+"), " ")
        .trim()
