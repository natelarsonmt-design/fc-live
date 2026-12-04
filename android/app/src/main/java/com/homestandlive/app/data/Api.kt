package com.homestandlive.app.data

import com.homestandlive.app.model.Conference
import com.homestandlive.app.model.Conferences
import com.homestandlive.app.model.FeedPlatform
import com.homestandlive.app.model.Game
import com.homestandlive.app.model.NewsItem
import com.homestandlive.app.model.Sport
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import org.w3c.dom.Element
import java.io.ByteArrayInputStream
import java.net.HttpURLConnection
import java.net.URI
import java.net.URL
import java.net.URLEncoder
import java.time.Duration
import java.time.Instant
import java.time.ZonedDateTime
import java.time.format.DateTimeFormatter
import java.util.Locale
import javax.xml.parsers.DocumentBuilderFactory

/** Plain HTTPS GETs on the IO dispatcher; null on any failure. */
object Http {
    suspend fun getText(
        url: String,
        noCache: Boolean = false,
        timeoutMs: Int = 12_000,
        headers: Map<String, String> = emptyMap(),
    ): String? =
        withContext(Dispatchers.IO) {
            runCatching {
                val conn = URL(url).openConnection() as HttpURLConnection
                conn.connectTimeout = timeoutMs
                conn.readTimeout = timeoutMs
                conn.useCaches = !noCache
                conn.setRequestProperty("Accept-Encoding", "identity")
                headers.forEach { (k, v) -> conn.setRequestProperty(k, v) }
                try {
                    if (conn.responseCode != 200) null
                    else conn.inputStream.use { it.readBytes().toString(Charsets.UTF_8) }
                } finally {
                    conn.disconnect()
                }
            }.getOrNull()
        }
}

/** Where a redirecting link points, without following it (HEAD); null when
 *  it doesn't redirect. */
suspend fun Http.redirectTarget(url: String, headers: Map<String, String> = emptyMap()): String? =
    withContext(Dispatchers.IO) {
        runCatching {
            val conn = URL(url).openConnection() as HttpURLConnection
            conn.instanceFollowRedirects = false
            conn.requestMethod = "HEAD"
            conn.connectTimeout = 8_000
            conn.readTimeout = 8_000
            headers.forEach { (k, v) -> conn.setRequestProperty(k, v) }
            try {
                if (conn.responseCode !in 300..399) null
                else conn.getHeaderField("Location")?.let { URL(URL(url), it).toString() }
            } finally {
                conn.disconnect()
            }
        }.getOrNull()
    }

// MARK: - Conference site endpoints (port of FCSportsAPI in DataService.swift).
// SIDEARM sites share one set of feeds, so only the host changes; PrestoSports
// sites are read through PrestoCalendar.

object FCSportsAPI {

    /** Homestand's calendar relay (server/ in the repo, a Cloudflare Worker).
     *  It asks each conference site at most once a minute for every app user,
     *  instead of every phone asking every 90 seconds. null = ask the
     *  conference site directly. Keep in step with FCSportsAPI.relay (Swift). */
    val RELAY: String? = "https://homestand-feeds.homestand-feeds.workers.dev"

    /** All games for every sport and school: two weeks back, four weeks out.
     *  From the relay when it answers, else straight from the conference site. */
    suspend fun fetchCalendar(conference: Conference, now: Instant = Instant.now()): List<FeedGame>? {
        RELAY?.let { relay ->
            val text = Http.getText("${relay.trimEnd('/')}/calendar/${conference.id}")
            when (conference.platform) {
                FeedPlatform.SIDEARM ->
                    text?.takeIf { it.trimStart().startsWith("[") }?.let { return FeedParser.parse(it) }
                // The relay serves the sports' iCalendar feeds one after another.
                FeedPlatform.PRESTO ->
                    text?.takeIf { it.startsWith("BEGIN:VCALENDAR") }?.let { return prestoGames(it, conference, now) }
            }
        }
        return fetchCalendarDirect(conference, now)
    }

    private fun prestoGames(ics: String, conference: Conference, now: Instant) =
        PrestoCalendar.feedGames(ics, conference, SampleData.forConference(conference).schools, now)

    /** Service quirk: `school_id` must be literal 0, never empty. */
    suspend fun fetchCalendarDirect(conference: Conference, now: Instant = Instant.now()): List<FeedGame>? {
        if (conference.platform == FeedPlatform.PRESTO) return fetchPrestoDirect(conference, now)
        val day = DateTimeFormatter.ofPattern("yyyy-MM-dd").withZone(conference.timeZone)
        val start = day.format(now.minus(Duration.ofDays(14)))
        val end = day.format(now.plus(Duration.ofDays(28)))
        val url = "${conference.baseURL}/services/responsive-calendar.ashx?start=$start&end=" +
            URLEncoder.encode("$end 23:59:59", "UTF-8").replace("+", "%20") +
            "&sport_id=0&school_id=0"
        val text = Http.getText(url) ?: return null
        return FeedParser.parse(text)
    }

    /** A PrestoSports conference's sport feeds, read one at a time, at most
     *  every 10 minutes per conference (PrestoCalendar.cached). */
    suspend fun fetchPrestoDirect(conference: Conference, now: Instant = Instant.now()): List<FeedGame>? {
        PrestoCalendar.cached(conference.id)?.let { return prestoGames(it, conference, now) }
        val feeds = mutableListOf<String>()
        for (sport in conference.prestoSports) {
            val url = PrestoCalendar.url(sport, conference, now) ?: continue
            Http.getText(url)?.takeIf { it.startsWith("BEGIN:VCALENDAR") }?.let { feeds.add(it) }
        }
        if (feeds.isEmpty()) return null
        val text = feeds.joinToString("\r\n")
        PrestoCalendar.store(conference.id, text)
        return prestoGames(text, conference, now)
    }

    suspend fun fetchStandingsHTML(conference: Conference, sport: Sport): String? {
        val path = conference.standingsPath(sport) ?: return null
        return Http.getText("${conference.baseURL}/standings.aspx?path=$path")
    }

    suspend fun fetchNews(conference: Conference): List<NewsItem>? =
        Http.getText(conference.newsURL)?.let { RSSParser.parse(it) }

    /** Direct-stream overrides, edited in the GitHub repo (streams.json). */
    private const val STREAM_MAP =
        "https://raw.githubusercontent.com/natelarsonmt-design/fc-live/main/streams.json"

    suspend fun fetchStreamMap(): StreamMap? = Http.getText(STREAM_MAP, noCache = true)?.let { StreamMap.parse(it) }

    /** The app names itself when reading box score pages (as the relay does). */
    const val USER_AGENT = "HomestandLive/1.0 (+https://homestandlive.com; support@homestandlive.com)"

    /** A box score page the app can read: SIDEARM boxscore.aspx (conference or
     *  school site) or a PrestoSports /boxscores/ page. naiastats.prestosports.com
     *  answers apps with a browser challenge, so its links are left to the
     *  Full stats button. */
    fun boxScoreURL(game: Game): String? = listOfNotNull(game.statsURL, game.liveStatsURL).firstOrNull { url ->
        val host = runCatching { URI(url).host }.getOrNull()?.lowercase() ?: return@firstOrNull false
        url.contains("boxscore", ignoreCase = true) && host != "naiastats.prestosports.com"
    }

    /** boxScoreURL, or a PrestoSports conference "/links/..." game link that
     *  redirects to a box score page (others lead to video or tickets). */
    suspend fun resolveBoxScoreURL(game: Game): String? {
        boxScoreURL(game)?.let { return it }
        val link = listOfNotNull(game.statsURL, game.liveStatsURL).firstOrNull(::isPrestoGameLink) ?: return null
        return Http.redirectTarget(link, mapOf("User-Agent" to USER_AGENT))
            ?.takeIf { it.contains("/boxscores/") && runCatching { URI(it).host }.getOrNull() != "naiastats.prestosports.com" }
    }

    fun isPrestoGameLink(url: String): Boolean {
        val uri = runCatching { URI(url) }.getOrNull() ?: return false
        val host = uri.host?.lowercase() ?: return false
        return uri.path.orEmpty().startsWith("/links/") &&
            Conferences.all.any { it.platform == FeedPlatform.PRESTO && host.endsWith(it.host) }
    }

    suspend fun fetchBoxScore(url: String): BoxScore? =
        Http.getText(url, headers = mapOf("User-Agent" to USER_AGENT))?.let { BoxscoreParser.parse(it) }
}

// MARK: - RSS (PrestoSports news feed)

object RSSParser {
    private val rfc822 = DateTimeFormatter.ofPattern("EEE, d MMM yyyy HH:mm:ss Z", Locale.US)

    fun parse(xml: String): List<NewsItem> {
        val doc = runCatching {
            val factory = DocumentBuilderFactory.newInstance()
            factory.isNamespaceAware = false
            runCatching { factory.setFeature("http://apache.org/xml/features/disallow-doctype-decl", true) }
            factory.newDocumentBuilder().parse(ByteArrayInputStream(xml.toByteArray(Charsets.UTF_8)))
        }.getOrNull() ?: return emptyList()

        val items = doc.getElementsByTagName("item")
        val out = mutableListOf<NewsItem>()
        for (i in 0 until items.length) {
            val item = items.item(i) as? Element ?: continue
            fun text(tag: String) = item.getElementsByTagName(tag).item(0)?.textContent?.trim().orEmpty()
            val title = text("title")
            if (title.isEmpty()) continue
            val link = text("link")
            val date = runCatching { ZonedDateTime.parse(text("pubDate"), rfc822).toInstant() }.getOrNull() ?: Instant.now()
            out.add(
                NewsItem(
                    id = link.ifEmpty { title },
                    headline = title,
                    sport = guessSport(title),
                    date = date,
                    summary = text("description").replace(Regex("<[^>]+>"), "").trim(),
                    link = link.takeIf { it.startsWith("http") },
                )
            )
        }
        return out
    }

    /** "w" for a women's-only headline, "m" for men's-only, else null. */
    private fun gender(h: String): String? {
        val women = "women" in h
        val men = "men's" in h.replace("women's", "")
        return when {
            women && !men -> "w"
            men && !women -> "m"
            else -> null
        }
    }

    fun guessSport(headline: String): Sport? {
        val h = headline.lowercase()
        return when {
            "football" in h -> Sport.FOOTBALL
            "women's basketball" in h -> Sport.WOMENS_BASKETBALL
            "men's basketball" in h || "basketball" in h -> Sport.MENS_BASKETBALL
            "beach volleyball" in h || "beach vb" in h -> Sport.BEACH_VOLLEYBALL
            "volleyball" in h -> Sport.VOLLEYBALL
            "soccer" in h -> if ("women" in h) Sport.WOMENS_SOCCER else Sport.MENS_SOCCER
            "softball" in h -> Sport.SOFTBALL
            "baseball" in h -> Sport.BASEBALL
            "wrestl" in h -> if ("women" in h) Sport.WOMENS_WRESTLING else Sport.WRESTLING
            "golf" in h -> if ("women" in h) Sport.WOMENS_GOLF else Sport.MENS_GOLF
            "cross country" in h || " xc " in " $h " -> when (gender(h)) {
                "w" -> Sport.WOMENS_CROSS_COUNTRY
                "m" -> Sport.MENS_CROSS_COUNTRY
                else -> Sport.CROSS_COUNTRY
            }
            "indoor" in h && "track" in h -> when (gender(h)) {
                "w" -> Sport.WOMENS_INDOOR_TRACK
                "m" -> Sport.MENS_INDOOR_TRACK
                else -> Sport.TRACK_AND_FIELD
            }
            "track" in h -> Sport.TRACK_AND_FIELD
            else -> null
        }
    }
}
