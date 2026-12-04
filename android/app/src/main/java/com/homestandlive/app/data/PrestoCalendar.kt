package com.homestandlive.app.data

import com.homestandlive.app.model.Conference
import com.homestandlive.app.model.School
import com.homestandlive.app.model.Sport
import java.time.Instant
import java.time.LocalDate
import java.time.LocalDateTime
import java.time.ZoneId
import java.time.ZoneOffset
import java.time.format.DateTimeFormatter

// Kotlin port of Shared/PrestoCalendar.swift.
//
// PrestoSports conference sites publish one iCalendar feed per sport, linked
// from each schedule page:
//   GET https://<host>/sports/<code>/<season>/schedule?print=ical
// Every VEVENT is one game: SUMMARY "(Men's Basketball) Away at Home (61-88)"
// ("vs." at a neutral site), the score in the same order as the teams, and a
// DESCRIPTION that adds the venue or tournament and the result ("Final - OT").
// This turns those events into the FeedGame rows the SIDEARM calendar gives,
// so FeedMapper reads both platforms.

object PrestoCalendar {

    /** The feed's sport code ("mbkb"); null for sports PrestoSports lists as
     *  meets (golf, cross country, track), which name no opponent. */
    fun code(sport: Sport): String? = when (sport) {
        Sport.FOOTBALL -> "fball"
        Sport.MENS_BASKETBALL -> "mbkb"
        Sport.WOMENS_BASKETBALL -> "wbkb"
        Sport.VOLLEYBALL -> "wvball"
        Sport.MENS_SOCCER -> "msoc"
        Sport.WOMENS_SOCCER -> "wsoc"
        Sport.BASEBALL -> "bsb"
        Sport.SOFTBALL -> "sball"
        else -> null
    }

    /** "2026-27": the season a date falls in. A new one starts in July. */
    fun season(on: Instant, zone: ZoneId): String {
        val d = on.atZone(zone)
        val start = if (d.monthValue >= 7) d.year else d.year - 1
        return "$start-" + "%02d".format((start + 1) % 100)
    }

    /** One sport's feed on the conference site. */
    fun url(sport: Sport, conference: Conference, now: Instant = Instant.now()): String? {
        val code = code(sport) ?: return null
        return "https://${conference.host}/sports/$code/${season(now, conference.timeZone)}/schedule?print=ical"
    }

    // MARK: Reading the feed

    /** Each VEVENT's properties, unfolded and unescaped. A date-only start
     *  is stored under "DTSTART;DATE". */
    fun events(ics: String): List<Map<String, String>> {
        val unfolded = ics.replace("\r\n", "\n").replace("\r", "\n").replace("\n ", "").replace("\n\t", "")
        val events = mutableListOf<Map<String, String>>()
        var current: MutableMap<String, String>? = null
        for (line in unfolded.split("\n")) {
            if (line.isEmpty()) continue
            if (line == "BEGIN:VEVENT") { current = mutableMapOf(); continue }
            if (line == "END:VEVENT") { current?.let { events.add(it) }; current = null; continue }
            val c = current ?: continue
            val colon = line.indexOf(':')
            if (colon < 0) continue
            val params = line.substring(0, colon).split(";")
            var key = params.first().uppercase()
            if (key == "DTSTART" && params.drop(1).any { it.uppercase() == "VALUE=DATE" }) key = "DTSTART;DATE"
            if (key !in c) c[key] = unescape(line.substring(colon + 1))
        }
        return events
    }

    private val ENTITIES = listOf(
        "&amp;" to "&", "&rsquo;" to "'", "&lsquo;" to "'", "&#39;" to "'", "&apos;" to "'",
        "&quot;" to "\"", "&ldquo;" to "\"", "&rdquo;" to "\"", "&ndash;" to "–", "&mdash;" to "—",
    )

    /** iCalendar text escapes, then the HTML entities PrestoSports leaves in. */
    fun unescape(value: String): String {
        val out = StringBuilder()
        var escaped = false
        for (ch in value) {
            if (escaped) {
                out.append(if (ch == 'n' || ch == 'N') ' ' else ch)
                escaped = false
            } else if (ch == '\\') {
                escaped = true
            } else {
                out.append(ch)
            }
        }
        var s = out.toString()
        for ((entity, text) in ENTITIES) s = s.replace(entity, text)
        return s
    }

    // MARK: Events → feed rows

    private val SCORE = Regex("""\s*\((\d+)-(\d+)\)$""")
    private val FINAL = Regex(""",?\s*Final[^,]*,\s*\d+-\d+\s*$""")
    private val CALLED_OFF = Regex("""(^|,\s*)(Postponed|Cancell?ed|Canceled)\s*$""", RegexOption.IGNORE_CASE)
    private val EXHIBITION = Regex("exhibition|scrimmage", RegexOption.IGNORE_CASE)
    private val POSTSEASON = Regex(
        "championship|tournament|playoff|semifinal|quarterfinal|first round|second round|opening round|final four",
        RegexOption.IGNORE_CASE,
    )

    data class Teams(val left: String, val right: String, val neutral: Boolean)

    /** The calendar rows for every game a member school plays, in the same
     *  window as the SIDEARM calendar (two weeks back, four weeks out).
     *  `schools` are the conference's own (SampleData.forConference). */
    fun feedGames(ics: String, conference: Conference, schools: List<School>, now: Instant = Instant.now()): List<FeedGame> {
        val members = mutableMapOf<String, Int>()
        for ((feedId, appId) in conference.schoolIDs) members[appId] = minOf(members[appId] ?: feedId, feedId)
        val names = schools.filter { it.id in members }

        fun resolve(raw: String): String? {
            val name = clean(raw)
            val id = conference.schoolId(raw) ?: conference.schoolId(name)
                ?: names.firstOrNull { it.name.equals(name, ignoreCase = true) }?.id
            return id?.takeIf { it in members }
        }

        val from = now.minusSeconds(14 * 86_400L)
        val to = now.plusSeconds(29 * 86_400L)
        val rows = mutableListOf<FeedGame>()
        val seen = mutableSetOf<Int>()

        for (event in events(ics)) {
            if (event["STATUS"]?.uppercase() == "CANCELLED") continue
            val sport = sport(event["CATEGORIES"]) ?: continue
            if (code(sport) == null) continue
            val when_ = start(event, conference.timeZone) ?: continue
            if (when_.instant < from || when_.instant > to) continue
            val full = event["SUMMARY"] ?: continue

            // "(Men's Basketball) Away at Home (61-88)"
            var summary = full
            if (summary.startsWith("(") && ')' in summary) summary = summary.substring(summary.indexOf(')') + 1).trim()
            var scores: Pair<Int, Int>? = null
            SCORE.find(summary)?.let { m ->
                scores = m.groupValues[1].toInt() to m.groupValues[2].toInt()
                summary = summary.substring(0, m.range.first)
            }
            val teams = split(summary, ::resolve) ?: continue
            val leftId = resolve(teams.left)
            val rightId = resolve(teams.right)
            if ((leftId == null && rightId == null) || clean(teams.left) == clean(teams.right)) continue

            // The rest of the description: venue, tournament, result. It
            // starts by repeating the category and summary.
            var rest = event["DESCRIPTION"].orEmpty()
            val at = if (full.isNotEmpty()) rest.indexOf(full) else -1
            if (at >= 0) rest = rest.substring(at + full.length)
            rest = rest.replace(Regex("""^\s*,\s*"""), "")
            rest = FINAL.replace(rest, "")
            if (scores == null && CALLED_OFF.containsMatchIn(rest)) continue // postponed to a date the feed doesn't give yet
            rest = rest.trim(' ', ',')

            val pieces = rest.split(" | ").map { it.trim() }.filter { it.isNotEmpty() }
            val exhibition = EXHIBITION.containsMatchIn("$rest $summary")
            val tournament = if (exhibition) null else pieces.firstOrNull { POSTSEASON.containsMatchIn(it) }
            val venue = event["LOCATION"]?.takeIf { it.isNotEmpty() }
                ?: pieces.filter { it != tournament }.joinToString(" | ").takeIf { it.isNotEmpty() }

            // One row from a member school's side: the home team when it is a
            // member, else the visitor.
            val schoolIsRight = rightId != null
            val schoolName = if (schoolIsRight) teams.right else teams.left
            val oppName = if (schoolIsRight) teams.left else teams.right
            val schoolId = (if (schoolIsRight) rightId else leftId)!!
            val oppId = if (schoolIsRight) leftId else rightId
            val indicator = if (teams.neutral) "N" else if (schoolIsRight) "H" else "A"
            val s = scores
            val teamScore = s?.let { if (schoolIsRight) it.second else it.first }
            val oppScore = s?.let { if (schoolIsRight) it.first else it.second }

            val link = event["URL"]?.takeIf { it.isNotEmpty() }
            val liveLink = link?.contains("prestolivestats") == true
            val id = stableId(event["UID"] ?: (summary + when_.local))
            if (!seen.add(id)) continue

            rows.add(
                FeedGame(
                    id = id,
                    date = when_.local,
                    dateUTC = when_.utc,
                    location = venue,
                    locationIndicator = indicator,
                    isConference = oppId != null && tournament == null && !exhibition,
                    sportShortname = sport.calendarPath,
                    school = school(members[schoolId], clean(schoolName)),
                    opponent = school(oppId?.let { members[it] }, clean(oppName)),
                    teamScore = teamScore,
                    opponentScore = oppScore,
                    boxscoreURL = if (s != null && !liveLink) link else null,
                    videoURL = null,
                    statsURL = if (liveLink || s == null) link else null,
                    type = if (exhibition) "S" else if (tournament == null) "R" else "P",
                    tournamentTitle = tournament,
                    resultText = null,
                    allDay = when_.utc == null,
                )
            )
        }
        return rows
    }

    private fun school(id: Int?, title: String) = FeedSchool(
        id = id, title = title, abbreviation = null, mascot = null, primaryBackground = null,
        youtubeUsername = null, imageURL = null, wins = null, losses = null, ties = null,
    )

    // MARK: Helpers

    /** "Women's Volleyball" → VOLLEYBALL; the feed's category is the sport. */
    fun sport(category: String?): Sport? {
        val name = category?.split(",")?.firstOrNull()?.trim() ?: return null
        if (name.equals("Women's Volleyball", ignoreCase = true)) return Sport.VOLLEYBALL
        return Sport.entries.firstOrNull { it.title.equals(name, ignoreCase = true) }
    }

    /** A team name without its national rank ("#14 Bellevue (NE)") or doubled spaces. */
    fun clean(name: String): String =
        name.replace(Regex("""^#\d+\s+"""), "").replace(Regex("""\s+"""), " ").trim()

    /** Splits "A at B" / "A vs. B". A name can itself contain " at "
     *  ("Southern University at New Orleans (LA) at Xavier (LA)"), so every
     *  split is tried and the one naming the most member schools wins. */
    fun split(summary: String, resolve: (String) -> String?): Teams? {
        var best: Teams? = null
        var bestScore = -1
        for (separator in listOf(" at ", " vs. ", " vs ")) {
            var from = 0
            while (true) {
                val i = summary.indexOf(separator, from)
                if (i < 0) break
                val left = summary.substring(0, i).trim()
                val right = summary.substring(i + separator.length).trim()
                if (left.isNotEmpty() && right.isNotEmpty()) {
                    val score = (if (resolve(left) == null) 0 else 1) + (if (resolve(right) == null) 0 else 1)
                    if (score > bestScore) {
                        best = Teams(left, right, separator != " at ")
                        bestScore = score
                    }
                }
                from = i + separator.length
            }
        }
        return best
    }

    data class Start(val instant: Instant, val local: String, val utc: String?)

    private val OUT = DateTimeFormatter.ofPattern("yyyy-MM-dd'T'HH:mm:ss")

    /** The start as the SIDEARM feed writes it: local "yyyy-MM-dd'T'HH:mm:ss"
     *  in the conference's zone, and UTC unless the game has a date only. */
    fun start(event: Map<String, String>, zone: ZoneId): Start? = runCatching {
        event["DTSTART;DATE"]?.let { day ->
            val d = LocalDate.parse(day.take(8), DateTimeFormatter.BASIC_ISO_DATE).atStartOfDay()
            return@runCatching Start(d.atZone(zone).toInstant(), OUT.format(d), null)
        }
        val raw = event["DTSTART"] ?: return@runCatching null
        val instant = if (raw.endsWith("Z")) {
            LocalDateTime.parse(raw.dropLast(1), DateTimeFormatter.ofPattern("yyyyMMdd'T'HHmmss")).toInstant(ZoneOffset.UTC)
        } else {
            LocalDateTime.parse(raw, DateTimeFormatter.ofPattern("yyyyMMdd'T'HHmmss")).atZone(zone).toInstant()
        }
        Start(instant, OUT.format(instant.atZone(zone)), OUT.format(instant.atOffset(ZoneOffset.UTC)))
    }.getOrNull()

    /** A game id from the event's UID that is the same on every device and
     *  on iOS (32-bit FNV-1a, made positive). */
    fun stableId(text: String): Int {
        var hash = 2_166_136_261L
        for (b in text.toByteArray(Charsets.UTF_8)) {
            hash = hash xor (b.toLong() and 0xFF)
            hash = (hash * 16_777_619L) and 0xFFFF_FFFFL
        }
        return (hash and 0x7FFF_FFFFL).toInt()
    }

    // MARK: Direct reads

    private const val MAX_AGE_MS = 10 * 60_000L
    private val cache = mutableMapOf<String, Pair<Long, String>>()

    /** When the relay can't answer, a phone reads the feeds itself: one
     *  sport after another, and each conference at most every 10 minutes
     *  (the feeds ask to be refreshed hourly). */
    fun cached(conferenceId: String, nowMs: Long = System.currentTimeMillis()): String? = synchronized(cache) {
        cache[conferenceId]?.takeIf { nowMs - it.first < MAX_AGE_MS }?.second
    }

    fun store(conferenceId: String, text: String, nowMs: Long = System.currentTimeMillis()) = synchronized(cache) {
        cache[conferenceId] = nowMs to text
    }
}
