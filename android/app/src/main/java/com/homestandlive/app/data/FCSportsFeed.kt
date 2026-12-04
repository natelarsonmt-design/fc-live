package com.homestandlive.app.data

import com.homestandlive.app.model.Game
import com.homestandlive.app.model.GameStatus
import com.homestandlive.app.model.GameTeamSide
import com.homestandlive.app.model.Conference
import com.homestandlive.app.model.Conferences
import com.homestandlive.app.model.MOUNTAIN
import com.homestandlive.app.model.MeetEntry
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
    /** Free text: "3rd of 11 Teams", "4th/9", "No Team Score", "TBA", "7:20 p.m.". */
    val resultText: String? = null,
    val allDay: Boolean? = null,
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
                resultText = r["result_text"].str,
                allDay = r["all_day"].bool,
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

    /** Frontier feed school_id → app school id (see Conference.schoolIDs). */
    val memberSchoolIDs: Map<Int, String> get() = Conferences.frontier.schoolIDs

    /** Every sport either conference lists, by SIDEARM shortname. */
    fun sport(shortname: String?): Sport? = Sport.fromPath(shortname)

    private val placeWords = Regex("(?i)\\b\\d+(st|nd|rd|th)\\b")
    private val placeOf = Regex("(?i)^T?\\d+\\s*(of|/)\\s*\\d+")

    /** A team finish from a meet row's result text ("3rd of 11 Teams",
     *  "4th/9", "T6 of 8", "Women: 5th / Men: 7th", "No Team Score"), or null
     *  for times and placeholders ("7:20 p.m.", "TBA", "All Day"). */
    fun placing(text: String?): String? {
        val t = text?.trim().orEmpty()
        if (t.isEmpty()) return null
        if (placeWords.containsMatchIn(t) || placeOf.containsMatchIn(t) || t.equals("No Team Score", ignoreCase = true)) return t
        return null
    }

    /** Sort key for a finish: the first number in it ("3rd of 11" → 3). */
    fun placeRank(result: String?): Int =
        result?.let { Regex("\\d+").find(it)?.value?.toIntOrNull() } ?: 999

    /** A row that is one team's line at a meet or tournament, not a matchup:
     *  golf, cross country and track always; other sports (a wrestling
     *  tournament) when there is no opponent and the result is a placing. */
    fun isMeetRow(row: FeedGame, sport: Sport): Boolean =
        sport.isMeetSport ||
            ((row.opponent?.id ?: 0) == 0 && row.teamScore == null && row.opponentScore == null && placing(row.resultText) != null)

    /** How long after tipoff a game without a posted score counts as live. */
    fun liveWindow(sport: Sport): Duration = when (sport) {
        Sport.FOOTBALL -> Duration.ofHours(4)
        Sport.BASEBALL, Sport.SOFTBALL -> Duration.ofMinutes(210)
        Sport.MENS_SOCCER, Sport.WOMENS_SOCCER -> Duration.ofMinutes(135)
        else -> Duration.ofMinutes(165)
    }

    private val isoLocal = DateTimeFormatter.ofPattern("yyyy-MM-dd'T'HH:mm:ss")

    fun date(row: FeedGame, zone: java.time.ZoneId = MOUNTAIN): Instant? {
        row.dateUTC?.let { s ->
            runCatching { return LocalDateTime.parse(s.take(19), isoLocal).toInstant(ZoneOffset.UTC) }
        }
        row.date?.let { s ->
            runCatching { return LocalDateTime.parse(s.take(19), isoLocal).atZone(zone).toInstant() }
        }
        return null
    }

    data class Catalog(val schools: List<School>, val games: List<Game>)

    /** Maps the raw feed into enriched schools + deduplicated games. */
    fun mapCatalog(
        feed: List<FeedGame>,
        base: List<School>,
        now: Instant = Instant.now(),
        conference: Conference = Conferences.frontier,
    ): Catalog {
        val byID = base.associateBy { it.id }.toMutableMap()
        val idMap = conference.schoolIDs.toMutableMap()
        fun dateOf(row: FeedGame) = date(row, conference.timeZone)
        // Schools missing from the id map are matched by name (e.g. a soccer
        // affiliate that only appears in season), or by another name the
        // conference site uses for them (Conference.schoolNames).
        for (row in feed) {
            val fs = row.school ?: continue
            val presto = fs.id ?: continue
            if (presto in idMap) continue
            val title = fs.title?.trim() ?: continue
            val known = base.firstOrNull { it.name.equals(title, ignoreCase = true) }
                ?: conference.schoolId(title)?.let { id -> base.firstOrNull { it.id == id } }
            known?.let { idMap[presto] = it.id }
        }

        // Pass 1: enrich member schools with live colors, logos, records.
        for (row in feed) {
            val fs = row.school ?: continue
            val presto = fs.id ?: continue
            val appID = idMap[presto] ?: "${conference.id}-$presto"
            var school = byID[appID] ?: School(
                id = appID,
                name = fs.title?.trim() ?: "School $presto",
                nickname = fs.mascot ?: "",
                abbreviation = fs.abbreviation ?: abbreviation(fs.title ?: "FC"),
                colorHex = "4FA3E3",
                secondaryHex = "FFFFFF",
                youtubeChannel = fs.youtubeUsername?.let { "https://www.youtube.com/@$it/streams" },
            )
            // Some sites leave every school at black ("#000000"): not a color.
            val hex = fs.primaryBackground?.trim('#', ' ')
            if (hex != null && hex.length == 6 && hex != "000000") school = school.copy(colorHex = hex)
            if (!fs.imageURL.isNullOrEmpty()) school = school.copy(logoPath = fs.imageURL)
            byID[appID] = school
        }

        val schools = base.map { byID[it.id] ?: it }.toMutableList()
        for (school in byID.values) if (schools.none { it.id == school.id }) schools.add(school)
        schools.sortBy { it.name }
        val byPresto = idMap.mapNotNull { (presto, appID) -> byID[appID]?.let { presto to it } }.toMap()

        fun pairKey(row: FeedGame, sport: Sport, date: Instant, presto: Int): String? {
            val opp = row.opponent?.id ?: return null
            if (opp == 0) return null
            return "${sport.name}|${date.epochSecond}|${minOf(presto, opp)}-${maxOf(presto, opp)}"
        }

        // Either school's copy may carry the SIDEARM live-stats link.
        val sidearmLinks = mutableMapOf<String, String>()
        for (row in feed) {
            val link = cleanURL(row.statsURL, conference) ?: continue
            if (!SidearmLiveStats.isSidearmLink(link)) continue
            val sport = sport(row.sportShortname) ?: continue
            val date = dateOf(row) ?: continue
            val presto = row.school?.id ?: continue
            val key = pairKey(row, sport, date, presto) ?: continue
            sidearmLinks.putIfAbsent(key, link)
        }

        // Pass 2: prefer the home school's copy of conference matchups.
        val seen = mutableSetOf<String>()
        val games = mutableListOf<Game>()
        val ordered = feed.sortedBy { if (it.locationIndicator == "H") 0 else 1 }
        val meetRows = linkedMapOf<String, MutableList<FeedGame>>()

        for (row in ordered) {
            val sport = sport(row.sportShortname) ?: continue
            val date = dateOf(row) ?: continue
            val fs = row.school ?: continue
            val presto = fs.id ?: continue
            val schoolSide = byPresto[presto] ?: continue

            // Meets: every school's row for the same event becomes one card.
            if (isMeetRow(row, sport)) {
                val title = meetTitle(row, sport)
                val day = row.date?.take(10) ?: date.atZone(conference.timeZone).toLocalDate().toString()
                meetRows.getOrPut("${sport.name}|$day|${title.lowercase()}") { mutableListOf() }.add(row)
                continue
            }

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

            val liveStats = cleanURL(row.statsURL, conference)
            val boxscore = cleanURL(row.boxscoreURL, conference)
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
                    videoURL = cleanURL(row.videoURL, conference),
                    statsURL = if (status == GameStatus.FINISHED) (boxscore ?: liveStats) else liveStats,
                    isConference = row.isConference ?: false,
                    liveStatsURL = sidearm,
                    postseason = postseasonName(row, sport),
                    isExhibition = row.type == "S",
                )
            )
        }
        for (rows in meetRows.values) {
            mapMeet(rows, byPresto, now, conference)?.let { games.add(it) }
        }
        games.sortBy { it.date }
        return Catalog(schools, games)
    }

    private fun meetTitle(row: FeedGame, sport: Sport): String =
        row.opponent?.title?.trim()?.takeIf { it.isNotEmpty() }
            ?: row.tournamentTitle?.trim()?.takeIf { it.isNotEmpty() }
            ?: sport.title

    /** One meet card from every conference school's row for it. Finished once
     *  any team has a placing; a past meet with no placings and no results
     *  link was canceled or never reported, so it is dropped. */
    private fun mapMeet(rows: List<FeedGame>, byPresto: Map<Int, School>, now: Instant, conference: Conference): Game? {
        val first = rows.first()
        val sport = sport(first.sportShortname) ?: return null
        val title = meetTitle(first, sport)
        val zone = conference.timeZone
        val day = first.date?.take(10)?.let { runCatching { java.time.LocalDate.parse(it) }.getOrNull() } ?: return null
        val timed = rows.filter { it.allDay != true && it.date?.endsWith("T00:00:00") == false }
        val allDay = timed.isEmpty()
        // All-day meets sit at local noon so the day reads right in any US time zone.
        val date = if (allDay) day.atTime(12, 0).atZone(zone).toInstant()
            else timed.mapNotNull { date(it, zone) }.minOrNull() ?: return null

        val entries = rows.mapNotNull { r -> r.school?.id?.let { byPresto[it] }?.let { MeetEntry(it, placing(r.resultText)) } }
            .groupBy { it.school.id }
            .map { (_, es) -> es.firstOrNull { it.result != null } ?: es.first() }
            .sortedWith(compareBy<MeetEntry> { placeRank(it.result) }.thenBy { it.school.name })
        if (entries.isEmpty()) return null

        val results = rows.firstNotNullOfOrNull { cleanURL(it.statsURL, conference) ?: cleanURL(it.boxscoreURL, conference) }
        val hasPlacing = entries.any { it.result != null }
        val today = now.atZone(zone).toLocalDate()
        val status = when {
            hasPlacing -> GameStatus.FINISHED
            !day.isBefore(today) -> GameStatus.UPCOMING
            results != null -> GameStatus.FINISHED
            else -> return null
        }
        val host = School(
            id = "meet-" + title.lowercase().replace(Regex("[^a-z0-9]+"), "-").trim('-'),
            name = title,
            nickname = "",
            abbreviation = abbreviation(title),
            colorHex = "3D4759",
            secondaryHex = "9EA2A2",
        )
        return Game(
            id = "meet-${rows.minOf { it.id }}",
            sport = sport,
            home = GameTeamSide(entries.first().school),
            away = GameTeamSide(host),
            date = date,
            status = status,
            period = if (status == GameStatus.FINISHED) "Final" else null,
            venue = rows.firstNotNullOfOrNull { it.location?.trim()?.takeIf { l -> l.isNotEmpty() } },
            videoURL = rows.firstNotNullOfOrNull { cleanURL(it.videoURL, conference) },
            statsURL = results,
            isConference = rows.any { it.isConference == true },
            postseason = postseasonName(first, sport),
            meet = title,
            entries = entries,
            allDay = allDay,
        )
    }

    /** "NAIA Football Championship Series" for postseason rows, else null. */
    fun postseasonName(row: FeedGame, sport: Sport? = null): String? {
        val title = row.tournamentTitle?.trim()
        if (row.type != "P" && title.isNullOrEmpty()) return null
        if (title.isNullOrEmpty()) return withSport("Postseason", sport)
        val cleaned = title.replace(Regex("^\\d{4}(-\\d{2,4})?\\s+"), "")
        return withSport(cleaned.ifEmpty { title }, sport)
    }

    private val sportWords = listOf("football", "basketball", "volleyball", "soccer", "baseball", "softball", "golf", "track", "cross country", "wrestling")

    /** "NAIA Championships" says nothing about the sport when several are on
     *  at once, so name it: "NAIA Volleyball Championships",
     *  "Men's Soccer · Postseason". Names that already say it stay as they are. */
    fun withSport(name: String, sport: Sport?): String {
        if (sport == null || sportWords.any { it in name.lowercase() }) return name
        return if (name.startsWith("NAIA ")) "NAIA ${sport.title} ${name.removePrefix("NAIA ")}" else "${sport.title} · $name"
    }

    fun abbreviation(title: String): String {
        val words = title.split(" ").filter { it.firstOrNull()?.isLetter() == true }
        if (words.size >= 2) return words.take(4).map { it.first() }.joinToString("").uppercase()
        return title.take(4).uppercase()
    }

    fun cleanURL(raw: String?, conference: Conference = Conferences.frontier): String? {
        var s = raw?.trim().orEmpty()
        if (s.isEmpty()) return null
        if (s.startsWith("/")) s = conference.baseURL + s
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
     *  cells are School, CONF, OVERALL in that order. `conference` matches
     *  the other names its site uses for schools. */
    fun parse(
        html: String,
        sport: Sport,
        schools: List<School>,
        conference: Conference? = null,
        fallbackSeason: String = "2026-27",
    ): StandingsTable? {
        val season = Regex("<caption[^>]*>\\s*(\\S+)", dotAll).find(html)?.groupValues?.get(1) ?: fallbackSeason
        val start = html.indexOf("<tbody>")
        if (start < 0) return null
        val end = html.indexOf("</tbody>", start)
        if (end < 0) return null
        val body = html.substring(start + 7, end)

        // Which mobile columns hold the records. Most sites show School, CONF,
        // OVERALL; some add win % (Sooner) or show points and no overall
        // record (SSAC soccer: School, CPts, Conf).
        val head = html.substring(0, start)
        val thead = head.lastIndexOf("<thead").let { if (it < 0) "" else head.substring(it) }
        val headers = Regex("<th class=\"hide-on-large[^\"]*\"[^>]*>(.*?)</th>", dotAll).findAll(thead)
            .map { stripTags(it.groupValues[1]).lowercase() }.toList()
        val (confCol, overallCol) = recordColumns(headers)

        val rows = mutableListOf<StandingRow>()
        for (chunk in body.split("<tr")) {
            if (!chunk.contains("schedule.aspx")) continue
            val cells = Regex("<td class=\"hide-on-large\"[^>]*>(.*?)</td>", dotAll).findAll(chunk)
                .map { it.groupValues[1] }.toList()
            if (cells.size <= maxOf(confCol, overallCol ?: 0)) continue

            val schoolCell = cells[0]
            // The name is the schedule link's text; after it come marks: a
            // national rank, "(#6)" or "[#9]", and clinch letters. Frontier
            // marks champions with ✻ or *; other sites append x/y/z letters
            // ("xyz", "X Y", "-- xy"), y = regular-season title.
            val rankRegex = Regex("[\\(\\[]#(\\d+)[\\)\\]]")
            val rank = rankRegex.find(schoolCell)?.groupValues?.get(1)?.toIntOrNull()
            val linked = Regex("<a [^>]*>(.*?)</a>", dotAll).find(schoolCell)?.groupValues?.get(1)
            var marks = if (linked == null) "" else stripTags(schoolCell.substringAfter("</a>"))
            var name = stripTags(linked ?: schoolCell).replace(Regex("\\s*" + rankRegex.pattern), "")
            Regex("\\s+[xyzXYZ](\\s?[xyzXYZ]){0,2}$").find(name)?.let {
                marks += it.value
                name = name.removeRange(it.range)
            }
            marks = marks.replace(rankRegex, "")
            val clinched = name.contains("✻") || name.endsWith("*") || marks.contains("✻") || marks.contains("*") ||
                marks.lowercase().contains("y")
            name = name.replace("✻", "").replace("*", "").trim()
            if (name.isEmpty()) continue

            val school = schools.firstOrNull { it.name.equals(name, ignoreCase = true) }
                ?: conference?.schoolId(name)?.let { id -> schools.firstOrNull { it.id == id } }
                ?: School(
                id = "st-" + name.lowercase().replace(" ", "-"),
                name = name,
                nickname = "",
                abbreviation = FeedMapper.abbreviation(name),
                colorHex = "3D4759",
                secondaryHex = "9EA2A2",
            )
            val overall = overallCol?.let { stripTags(cells[it]) } ?: "—"
            rows.add(StandingRow(school, "", stripTags(cells[confCol]), overall, rank, clinched))
        }
        if (rows.isEmpty()) return null
        return StandingsTable(sport, season, rows)
    }

    /** The conference and overall record columns among the mobile headers
     *  (lowercased); School, CONF, OVERALL when a page has no headers. */
    fun recordColumns(headers: List<String>): Pair<Int, Int?> {
        if (headers.isEmpty()) return 1 to 2
        val usable = headers.indices.drop(1).filter {
            val h = headers[it]
            "%" !in h && "pts" !in h && !h.startsWith("pct")
        }
        val overall = usable.firstOrNull { headers[it].startsWith("overall") || headers[it] == "ovr" || headers[it] == "ovl" }
        return (usable.firstOrNull { it != overall } ?: 1) to overall
    }
}

internal fun stripTags(html: String): String =
    html.replace(Regex("<[^>]+>"), " ")
        .replace("&amp;", "&")
        .replace("&#39;", "'")
        .replace("&nbsp;", " ")
        .replace(Regex("\\s+"), " ")
        .trim()
