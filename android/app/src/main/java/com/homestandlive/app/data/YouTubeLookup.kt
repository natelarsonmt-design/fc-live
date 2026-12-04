package com.homestandlive.app.data

import com.homestandlive.app.model.Game
import com.homestandlive.app.model.GameStatus
import com.homestandlive.app.model.School
import com.homestandlive.app.model.Sport
import kotlinx.coroutines.sync.Mutex
import kotlinx.coroutines.sync.withLock
import kotlinx.serialization.json.JsonArray
import kotlinx.serialization.json.JsonElement
import kotlinx.serialization.json.JsonObject
import java.net.URI
import java.time.Duration
import java.time.Instant
import java.time.LocalDate
import java.time.ZoneId
import java.time.temporal.ChronoUnit
import kotlin.math.abs

/**
 * Most schools list their YouTube channel, not the game's video, as the
 * stream link. To play a game the moment Watch is tapped, this reads the
 * channel's Live tab (the public page, as a browser would) and picks the
 * broadcast whose title names the game's teams and sport and whose date
 * fits the game. Swift twin: Shared/YouTubeLookup.swift.
 */
object YouTubeLookup {
    data class Broadcast(
        val id: String,
        val title: String,
        val live: Boolean = false,
        /** Exact start of a scheduled stream, when the page gives it. */
        val startTime: Instant? = null,
        /** "Scheduled for 12/5/26, 6:30 PM": the day only. */
        val scheduledDay: LocalDate? = null,
        /** "Streamed 13 hours ago", "5d ago". */
        val age: String? = null,
    )

    /** The channel's root for @handle, /channel/, /c/ and /user/ links;
     *  null for single videos and other sites. */
    fun channelURL(url: String?): String? {
        val uri = runCatching { URI(url?.trim() ?: return null) }.getOrNull() ?: return null
        val host = uri.host?.lowercase() ?: return null
        if (!(host == "youtube.com" || host.endsWith(".youtube.com"))) return null
        val parts = (uri.path ?: "").split("/").filter { it.isNotEmpty() }
        val first = parts.firstOrNull() ?: return null
        return when {
            first.startsWith("@") -> "https://www.youtube.com/$first"
            first in setOf("channel", "c", "user") && parts.size >= 2 -> "https://www.youtube.com/$first/${parts[1]}"
            else -> null
        }
    }

    // MARK: fetch

    private class Cached(val at: Instant, val list: List<Broadcast>)
    private val cache = mutableMapOf<String, Cached>()
    private val lock = Mutex()

    /** The video id of the game's broadcast on its channel link, or null. */
    suspend fun find(game: Game, now: Instant = Instant.now()): String? {
        val channel = channelURL(game.videoURL) ?: return null
        val list = lock.withLock {
            cache[channel]?.takeIf { Duration.between(it.at, now).seconds < 180 }?.list
        } ?: run {
            val html = Http.getText(
                "$channel/streams",
                headers = mapOf("User-Agent" to FCSportsAPI.USER_AGENT, "Accept-Language" to "en-US,en;q=0.8"),
                timeoutMs = 10_000,
            ) ?: return null
            broadcasts(html).also { found -> lock.withLock { cache[channel] = Cached(now, found) } }
        }
        return pick(game, list, now)?.id
    }

    // MARK: doubleheaders

    private class Start(val at: Instant?)
    private val starts = mutableMapOf<String, Start>()

    /** Seconds into a finished stream where the game begins, when the stream
     *  also carried an earlier game (a doubleheader's women's game, then the
     *  men's); null to play from the top. */
    suspend fun startOffset(videoID: String, game: Game): Int? {
        if (game.status != GameStatus.FINISHED) return null
        val start = lock.withLock { starts[videoID] } ?: run {
            val html = Http.getText(
                "https://www.youtube.com/watch?v=$videoID",
                headers = mapOf("User-Agent" to FCSportsAPI.USER_AGENT, "Accept-Language" to "en-US,en;q=0.8"),
                timeoutMs = 8_000,
            ) ?: return null
            Start(streamStart(html)).also { s -> lock.withLock { starts[videoID] = s } }
        }
        return offset(start.at ?: return null, game.date)
    }

    /** When a finished live stream went on the air ("startTimestamp" on its
     *  watch page); null for uploads and streams still live. */
    fun streamStart(html: String): Instant? {
        if (!html.contains("\"endTimestamp\":\"")) return null
        val raw = Regex("\"startTimestamp\":\"([^\"]+)\"").find(html)?.groupValues?.get(1) ?: return null
        return runCatching { java.time.OffsetDateTime.parse(raw).toInstant() }.getOrNull()
    }

    /** A stream that began 45+ minutes before the game's tip carried another
     *  game first: start a minute before the scheduled tip. */
    fun offset(streamStart: Instant, gameStart: Instant): Int? {
        val seconds = Duration.between(streamStart, gameStart).seconds
        return if (seconds >= 45 * 60) (seconds - 60).toInt() else null
    }

    // MARK: page

    /** The broadcasts listed on a channel page, newest first. */
    fun broadcasts(html: String): List<Broadcast> {
        val data = initialData(html) ?: return emptyList()
        val out = mutableListOf<Broadcast>()
        val seen = mutableSetOf<String>()
        fun walk(e: JsonElement?) {
            when (e) {
                is JsonObject -> {
                    for (key in listOf("videoWithContextRenderer", "videoRenderer", "gridVideoRenderer")) {
                        e[key].obj?.let { v -> classic(v)?.let { if (seen.add(it.id)) out += it }; return }
                    }
                    e["lockupViewModel"].obj?.let { v -> lockup(v)?.let { if (seen.add(it.id)) out += it }; return }
                    e.values.forEach(::walk)
                }
                is JsonArray -> e.forEach(::walk)
                else -> {}
            }
        }
        walk(data)
        return out
    }

    /** ytInitialData: a JSON object on desktop pages, a JS string of it on
     *  mobile ones. */
    internal fun initialData(html: String): JsonElement? {
        val marker = "ytInitialData = "
        val at = html.indexOf(marker).takeIf { it >= 0 } ?: return null
        val start = at + marker.length
        if (start >= html.length) return null
        if (html[start] == '\'') {
            val sb = StringBuilder()
            var i = start + 1
            while (i < html.length) {
                val c = html[i]
                if (c == '\'') break
                if (c == '\\' && i + 1 < html.length) {
                    val n = html[i + 1]
                    when {
                        n == 'x' && i + 3 < html.length -> { sb.append(html.substring(i + 2, i + 4).toInt(16).toChar()); i += 4 }
                        n == 'u' && i + 5 < html.length -> { sb.append(html.substring(i + 2, i + 6).toInt(16).toChar()); i += 6 }
                        n == 'n' -> { sb.append('\n'); i += 2 }
                        else -> { sb.append(n); i += 2 }
                    }
                    continue
                }
                sb.append(c); i++
            }
            return parseJson(sb.toString())
        }
        val end = html.indexOf(";</script>", start).takeIf { it > 0 } ?: return null
        return parseJson(html.substring(start, end))
    }

    private fun text(e: JsonElement?): String? =
        e["simpleText"].str ?: e["runs"].arr?.joinToString("") { it["text"].str.orEmpty() }?.takeIf { it.isNotEmpty() }
            ?: e["content"].str

    /** videoWithContextRenderer (mobile) / videoRenderer (desktop, older). */
    private fun classic(v: JsonObject): Broadcast? {
        val id = v["videoId"].str ?: return null
        val title = text(v["headline"]) ?: text(v["title"]) ?: return null
        val raw = v.toString()
        val start = v["upcomingEventData"]["startTime"].str?.toLongOrNull()?.let { Instant.ofEpochSecond(it) }
        return Broadcast(
            id, title,
            live = "\"style\":\"LIVE\"" in raw || "BADGE_STYLE_TYPE_LIVE_NOW" in raw,
            startTime = start,
            age = text(v["publishedTimeText"]),
        )
    }

    /** lockupViewModel (desktop, current). */
    private fun lockup(v: JsonObject): Broadcast? {
        val id = v["contentId"].str ?: return null
        if (v["contentType"].str?.contains("VIDEO") != true) return null
        val md = v["metadata"]["lockupMetadataViewModel"]
        val title = md["title"]["content"].str ?: return null
        val parts = mutableListOf<String>()
        fun texts(e: JsonElement?) {
            when (e) {
                is JsonObject -> { e["text"]["content"].str?.let(parts::add); e.values.forEach(::texts) }
                is JsonArray -> e.forEach(::texts)
                else -> {}
            }
        }
        texts(md["metadata"])
        val image = v["contentImage"]?.toString().orEmpty()
        val scheduled = parts.firstOrNull { it.startsWith("Scheduled for") || it.startsWith("Premieres") }
        return Broadcast(
            id, title,
            live = "BADGE_STYLE_LIVE" in image || "\"text\":\"LIVE\"" in image,
            scheduledDay = scheduled?.let(::scheduledDay),
            age = parts.firstOrNull { it.endsWith("ago") },
        )
    }

    private val scheduledRegex = Regex("""(\d{1,2})/(\d{1,2})/(\d{2,4})""")

    internal fun scheduledDay(text: String): LocalDate? {
        val m = scheduledRegex.find(text) ?: return null
        val (mo, d, y) = m.destructured
        val year = y.toInt().let { if (it < 100) 2000 + it else it }
        return runCatching { LocalDate.of(year, mo.toInt(), d.toInt()) }.getOrNull()
    }

    // MARK: matching

    private val ageRegex = Regex("""(\d+)\s*(seconds?|minutes?|mins?|hours?|hrs?|days?|weeks?|months?|years?|mo|[smhdwy])\s+ago""")

    /** When a broadcast went out, give or take: (estimate, tolerance). */
    internal fun streamedAt(age: String, now: Instant): Pair<Instant, Duration>? {
        val m = ageRegex.find(age.lowercase()) ?: return null
        val n = m.groupValues[1].toLong()
        val unit = m.groupValues[2]
        return when {
            unit.startsWith("s") || unit == "m" || unit.startsWith("min") -> now.minusSeconds(n * 60) to Duration.ofHours(10)
            unit.startsWith("h") -> now.minus(n, ChronoUnit.HOURS) to Duration.ofHours(10)
            unit.startsWith("d") -> now.minus(n, ChronoUnit.DAYS) to Duration.ofHours(36)
            unit.startsWith("w") -> now.minus(n * 7 + 3, ChronoUnit.DAYS) to Duration.ofDays(4)
            unit.startsWith("mo") -> now.minus(n * 30 + 15, ChronoUnit.DAYS) to Duration.ofDays(17)
            else -> null   // a year or more: not this season's game
        }
    }

    private val sportWords = mapOf(
        "basketball" to setOf("basketball", "bball", "hoops", "mbb", "wbb", "mbkb", "wbkb"),
        "volleyball" to setOf("volleyball", "vball"),
        "football" to setOf("football"),
        "soccer" to setOf("soccer", "msoc", "wsoc"),
        "baseball" to setOf("baseball"),
        "softball" to setOf("softball"),
        "wrestling" to setOf("wrestling"),
        "hockey" to setOf("hockey"),
        "golf" to setOf("golf"),
        "track" to setOf("track"),
        "cross country" to setOf("cross country", "xc"),
    )
    private val womenWords = setOf("women", "womens", "woman", "lady", "ladies", "girls", "wbb", "wbkb", "wsoc")
    private val menWords = setOf("men", "mens", "boys", "mbb", "mbkb", "msoc")
    private val commonWords = setOf(
        "university", "college", "state", "of", "the", "and", "at", "vs", "school", "institute",
        "montana", "oregon", "idaho", "dakota", "washington", "nebraska", "iowa", "kansas", "california", "arizona",
        "north", "south", "east", "west", "northern", "southern", "eastern", "western", "central", "tech",
        "christian", "saint", "st", "mount", "mt", "valley", "city", "new", "lake", "river", "county", "community",
    )

    internal fun norm(s: String) =
        " " + s.lowercase().replace("’", "'").replace("'", "").replace(Regex("[^a-z0-9]+"), " ").trim() + " "

    private fun has(title: String, phrase: String) = phrase.isNotBlank() && title.contains(norm(phrase))

    /** How plainly the title names a school: its name, abbreviation or
     *  nickname, else one of its less common words. */
    private fun teamScore(title: String, school: School): Int = when {
        has(title, school.name) -> 4
        school.abbreviation.length >= 3 && has(title, school.abbreviation) -> 4
        school.nickname.length >= 4 && has(title, school.nickname) -> 3
        norm(school.name).split(" ").any { it.length >= 4 && it !in commonWords && has(title, it) } -> 2
        else -> 0
    }

    private fun sportOf(sport: Sport): String? {
        val t = sport.title.lowercase()
        return sportWords.keys.firstOrNull { t.contains(it) }
    }

    private fun genderOf(sport: Sport): Char? = when {
        sport.title.startsWith("Women's") -> 'F'
        sport.title.startsWith("Men's") -> 'M'
        sport == Sport.VOLLEYBALL || sport == Sport.BEACH_VOLLEYBALL || sport == Sport.SOFTBALL -> 'F'
        sport == Sport.FOOTBALL || sport == Sport.BASEBALL || sport == Sport.WRESTLING -> 'M'
        else -> null
    }

    /** The game's broadcast among a channel's, or null when none fits. */
    fun pick(game: Game, list: List<Broadcast>, now: Instant, zone: ZoneId = ZoneId.systemDefault()): Broadcast? {
        val gameDay = game.date.atZone(zone).toLocalDate()
        val sport = sportOf(game.sport)
        val gender = genderOf(game.sport)
        val onNow = game.status == GameStatus.LIVE ||
            abs(Duration.between(game.date, now).toMinutes()) < 4 * 60 && game.status != GameStatus.FINISHED
        var best: Broadcast? = null
        var bestScore = Int.MIN_VALUE
        for (b in list) {
            val title = norm(b.title)
            // Both teams named: the channel's own school is in every title.
            val home = teamScore(title, game.home.school)
            val away = teamScore(title, game.away.school)
            if (minOf(home, away) < 2) continue
            val teams = home + away
            // Another sport named: not this game.
            val named = sportWords.filterValues { words -> words.any { has(title, it) } }.keys
            if (named.isNotEmpty() && sport != null && sport !in named) continue
            val time = when {
                b.live -> if (onNow) 4 else -1
                b.startTime != null -> if (abs(Duration.between(b.startTime, game.date).toHours()) <= 6) 3 else -1
                b.scheduledDay != null -> if (abs(ChronoUnit.DAYS.between(b.scheduledDay, gameDay)) <= 1) 3 else -1
                b.age != null -> streamedAt(b.age, now)?.let { (at, tol) ->
                    if (Duration.between(at, game.date).abs() <= tol) 3 else -1
                } ?: -1
                else -> -1
            }
            if (time < 0) continue
            val women = womenWords.any { has(title, it) }
            val men = !women && menWords.any { has(title, it) }
            val g = when {
                gender == null || (!women && !men) -> 0
                (gender == 'F') == women -> 2
                else -> -2   // a doubleheader often runs as one stream
            }
            val score = teams + time + g + (if (sport != null && sport in named) 2 else 0)
            if (score > bestScore) { best = b; bestScore = score }
        }
        if (best != null) return best
        // A live game whose stream title names no team: the channel's only live stream.
        if (onNow) list.filter { it.live }.singleOrNull()?.let { return it }
        return null
    }
}
