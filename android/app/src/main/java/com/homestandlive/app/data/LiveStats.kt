package com.homestandlive.app.data

import com.homestandlive.app.model.Game
import com.homestandlive.app.model.GameStatus
import com.homestandlive.app.model.MOUNTAIN
import com.homestandlive.app.model.StatLine
import kotlinx.serialization.json.JsonElement
import java.net.URI
import java.time.Duration
import java.time.LocalDate
import java.time.format.DateTimeFormatter
import java.util.concurrent.ConcurrentHashMap

// Kotlin port of Shared/LiveStats.swift.
//
// Schools on SIDEARM link "Live Stats" pages like
//   https://gobattlinbears.com/sidearmstats/mbball/summary
// which read one JSON document per school + sport (its current or latest game):
//   https://sidearmstats.com/<folder>/<sport>/game.json?detail=full
// PrestoSports-run schools refuse automated requests, so they aren't covered.

data class LiveGameStats(
    val hasStarted: Boolean,
    val isComplete: Boolean,
    val gameDate: String?,
    val periodName: String,
    val period: Int,
    val periodsRegulation: Int,
    val clockSeconds: Int?,
    val away: Side,
    val home: Side,
    val fullKeys: Map<String, String>,
    val recentPlays: List<Play>,
) {
    data class Side(
        val name: String,
        val score: Int?,
        val periodScores: List<String>,
        val totals: Map<String, String>,
        val leaders: List<Leader>,
        /** Box-score lines from the feed's player group, SIDEARM column names. */
        val players: List<BoxScore.PlayerLine> = emptyList(),
        val playerLabels: List<String> = emptyList(),
        /** Other sports' player tables (Passing, Rushing, ...; Batting, Pitching). */
        val groups: List<BoxScore.PlayerGroup> = emptyList(),
    )

    data class Leader(val category: String, val player: String, val number: String?, val value: String)

    data class Play(val isHome: Boolean?, val narrative: String, val time: String, val score: String?)

    val isLive get() = hasStarted && !isComplete

    private val clockRuns get() = periodName !in setOf("Inning", "Set", "Game")

    /** "8:42 · 2nd Half", "Final", "Final/OT". */
    val statusText: String
        get() {
            if (isComplete) {
                return if (period > periodsRegulation) "Final/${overtimeLabel(period - periodsRegulation)}" else "Final"
            }
            if (!hasStarted) return "Pregame"
            val label = periodLabel(period)
            val secs = clockSeconds
            return if (secs != null && clockRuns) "${clock(secs)} · $label" else label
        }

    fun periodLabel(p: Int): String {
        if (p > periodsRegulation && clockRuns) return overtimeLabel(p - periodsRegulation)
        return when (periodName) {
            "Quarter" -> "Q$p"
            "Inning" -> "${ordinal(p)} Inn"
            else -> "${ordinal(p)} $periodName"
        }
    }

    val periodHeaders: List<String>
        get() {
            val count = maxOf(away.periodScores.size, home.periodScores.size)
            return (1..count).map { p ->
                if (p > periodsRegulation && clockRuns) overtimeLabel(p - periodsRegulation) else p.toString()
            }
        }

    /** Away-vs-home rows, curated for known sports; anything else falls back
     *  to every shared stat (labelled by the feed's long names). */
    val statLines: List<StatLine>
        get() {
            val shared = away.totals.keys intersect home.totals.keys
            val lines = mutableListOf<StatLine>()
            for ((key, label) in preferredKeys) {
                if (key !in shared) continue
                val a = away.totals[key].orEmpty()
                val h = home.totals[key].orEmpty()
                if (a.isEmpty() && h.isEmpty()) continue
                lines.add(StatLine(label, a, h))
            }
            if (lines.isEmpty()) {
                for (key in shared.sorted()) {
                    val a = away.totals[key].orEmpty()
                    val h = home.totals[key].orEmpty()
                    if (a.isEmpty() && h.isEmpty()) continue
                    lines.add(StatLine(fullKeys[key] ?: key, a, h))
                    if (lines.size == 14) break
                }
            }
            return lines
        }

    fun boxScore(awayName: String, homeName: String) = BoxScore(
        periodHeaders = periodHeaders,
        lineRows = listOf(
            BoxScore.LineRow(awayName, away.periodScores, away.score?.toString() ?: "–"),
            BoxScore.LineRow(homeName, home.periodScores, home.score?.toString() ?: "–"),
        ),
        teams = listOf(away to awayName, home to homeName)
            .filter { (side, _) -> side.players.isNotEmpty() || side.groups.isNotEmpty() }
            .map { (side, name) ->
                BoxScore.TeamTotals(name, emptyList(), emptyMap(), null, side.players, side.playerLabels, side.groups)
            },
    )

    /** Copies live score + clock onto a game so cards and the hero update. */
    fun apply(to: Game): Game {
        if (!hasStarted) return to
        return to.copy(
            away = away.score?.let { to.away.copy(score = it) } ?: to.away,
            home = home.score?.let { to.home.copy(score = it) } ?: to.home,
            period = statusText,
            status = if (isComplete) GameStatus.FINISHED else GameStatus.LIVE,
        )
    }

    companion object {
        fun overtimeLabel(n: Int) = if (n <= 1) "OT" else "${n}OT"
        fun clock(seconds: Int) = "%d:%02d".format(seconds / 60, seconds % 60)
        fun ordinal(n: Int): String {
            val suffix = when {
                n % 100 in 11..13 -> "th"
                n % 10 == 1 -> "st"
                n % 10 == 2 -> "nd"
                n % 10 == 3 -> "rd"
                else -> "th"
            }
            return "$n$suffix"
        }

        private val preferredKeys = listOf(
            "Fgam" to "Field Goals", "ShootingPercentage" to "FG %", "Tpam" to "3-Pointers",
            "Tppercentage" to "3PT %", "Ftma" to "Free Throws", "TotalRebounds" to "Rebounds",
            "OffensiveRebounds" to "Off. Rebounds", "Assists" to "Assists", "Turnovers" to "Turnovers",
            "Steals" to "Steals", "Blocks" to "Blocks", "PointsInPaint" to "Points in Paint",
            "PointsOffTurnovers" to "Points off TO", "PointsFromBench" to "Bench Points",
            "LargestLead" to "Largest Lead",
            "FirstDowns" to "First Downs", "Plays" to "Total Offense", "RushYards" to "Rushing Yards",
            "RushAttempts" to "Rush Attempts", "PassYards" to "Passing Yards", "Passing" to "Comp-Att-Int",
            "ThirdEff" to "3rd Down", "FourthEff" to "4th Down", "Penalties" to "Penalties",
            "FumbLost" to "Fumbles Lost", "Possession" to "Possession",
        )
    }
}

object LiveStatsParser {
    val leaderOrder = listOf("Points", "Rebounds", "Assists", "Passing", "Rushing", "Receiving",
        "Kills", "Digs", "Hits", "RBI")

    fun parse(text: String): LiveGameStats? {
        val root = parseJson(text) ?: return null
        val g = root["Game"].obj ?: return null
        val homeTeam = g["HomeTeam"].obj ?: return null
        val visitingTeam = g["VisitingTeam"].obj ?: return null
        val stats = root["Stats"]
        val leaders = root["Leaders"]

        fun side(team: JsonElement, key: String): LiveGameStats.Side {
            val totals = stats[key]["Totals"]["Values"].obj
                ?.mapNotNull { (k, v) -> v.str?.let { k to it } }?.toMap().orEmpty()
            val list = mutableListOf<LiveGameStats.Leader>()
            leaders[key].obj?.let { byCategory ->
                val ordered = leaderOrder.filter { it in byCategory } + byCategory.keys.filter { it !in leaderOrder }.sorted()
                for (category in ordered) {
                    val top = byCategory[category].arr?.firstOrNull() ?: continue
                    val player = top["Player"]
                    val name = listOfNotNull(player["FirstName"].str?.trim(), player["LastName"].str?.trim())
                        .filter { it.isNotEmpty() }.joinToString(" ")
                    val value = top["Value"].str.orEmpty()
                    if (name.isEmpty() || value.isEmpty() || value == "0") continue
                    if (list.any { it.category == category }) continue
                    list.add(LiveGameStats.Leader(category, name, player["UniformNumber"].str, value))
                }
            }
            val (playerLabels, players) = players(stats[key]["PlayerGroups"])
            return LiveGameStats.Side(
                name = cleanName(team["Name"].str.orEmpty()),
                score = team["Score"].int,
                periodScores = team["PeriodScores"].arr?.map { it.str.orEmpty() }.orEmpty(),
                totals = totals,
                leaders = list,
                players = players,
                playerLabels = playerLabels,
                groups = playerGroups(stats[key]["PlayerGroups"]),
            )
        }

        val clockDirection = g["Rules"]["ClockDirection"].str
        val base = LiveGameStats(
            hasStarted = g["HasStarted"].bool ?: false,
            isComplete = g["IsComplete"].bool ?: false,
            gameDate = g["Date"].str,
            periodName = g["Rules"]["PeriodName"].str ?: "Period",
            period = maxOf(g["Period"].int ?: 1, 1),
            periodsRegulation = maxOf(g["PeriodsRegulation"].int ?: 2, 1),
            clockSeconds = if (clockDirection == "None") null else g["ClockSeconds"].int,
            away = side(visitingTeam, "VisitingTeam"),
            home = side(homeTeam, "HomeTeam"),
            fullKeys = stats["HomeTeam"]["Totals"]["FullKey"].obj
                ?.mapNotNull { (k, v) -> v.str?.let { k to it } }?.toMap().orEmpty(),
            recentPlays = emptyList(),
        )
        val plays = g["LastPlays"].arr?.mapNotNull { play ->
            if (play.obj == null) return@mapNotNull null
            val text = play["Narrative"].str?.trim().orEmpty()
            if (text.isEmpty()) return@mapNotNull null
            var time = play["Period"].int?.let { base.periodLabel(it) }.orEmpty()
            val secs = play["ClockSeconds"].int
            if (secs != null && base.clockSeconds != null) time += " ${LiveGameStats.clock(secs)}"
            val a = play["Score"]["VisitingTeam"].int
            val h = play["Score"]["HomeTeam"].int
            LiveGameStats.Play(
                isHome = play["Team"].str?.let { it == "HomeTeam" },
                narrative = text,
                time = time.trim(),
                score = if (a != null && h != null) "$a-$h" else null,
            )
        }.orEmpty()
        return base.copy(recentPlays = plays)
    }

    private val basketballFields = listOf("Minutes", "Fgam", "Tpam", "Ftma", "OffensiveRebounds",
        "DefensiveRebounds", "TotalRebounds", "Assists", "Steals", "Blocks", "Turnovers", "PersonalFouls", "Points")

    /** Basketball's "Players" group, in the SIDEARM box score's columns
     *  (other sports' groups aren't mapped yet). */
    /** Live player tables for sports other than basketball, each with the
     *  feed's own column labels. Group order: see groupRank. */
    fun playerGroups(groups: JsonElement?): List<BoxScore.PlayerGroup> {
        val all = groups.obj ?: return emptyList()
        if (all["Players"]["Key"].obj?.containsKey("Fgam") == true) return emptyList()
        return all.mapNotNull { (id, g) ->
            val key = g["Key"].obj ?: return@mapNotNull null
            val fields = key.keys.filter { it !in liveMeta }
            if (fields.isEmpty()) return@mapNotNull null
            val labels = fields.map { key[it].str?.trim()?.takeIf(String::isNotEmpty) ?: it }
            val players = g["Values"].arr.orEmpty().mapNotNull { row ->
                val name = row["Name"].str?.trim().orEmpty()
                if (name.isEmpty() || name.lowercase() == "team") return@mapNotNull null
                BoxScore.PlayerLine(
                    row["Uni"].str.orEmpty().trim(), BoxScore.displayName(name), row["Position"].str?.trim() == "*",
                    fields.indices.associate { i -> labels[i] to row[fields[i]].str.orEmpty().trim() },
                )
            }
            if (players.isEmpty()) null else BoxScore.PlayerGroup(g["Title"].str?.trim() ?: id, labels.distinct(), players)
        }.sortedBy { groupRank(it.title) }
    }

    private val liveMeta = setOf("Uni", "Name", "Position", "CurrentlyInGame", "PersonId", "Team")

    /** Same order on every platform (the Apple decoder doesn't keep JSON order). */
    private val groupOrder = listOf("passing", "rushing", "receiving", "tackling", "sacks", "pass defense",
        "interceptions", "fumbles", "fumble returns", "field goals", "pats", "punting", "kickoffs", "kick returns",
        "punt returns", "scoring", "other", "batting", "hitting", "pitching", "fielding", "players", "attack",
        "serving", "blocking", "goalkeeping", "goalies")

    fun groupRank(title: String): Int = groupOrder.indexOf(title.lowercase()).let { if (it < 0) groupOrder.size else it }

    fun players(groups: JsonElement?): Pair<List<String>, List<BoxScore.PlayerLine>> {
        val none = emptyList<String>() to emptyList<BoxScore.PlayerLine>()
        val all = groups.obj ?: return none
        val group = all["Players"]?.takeIf { it.obj != null } ?: return none
        val key = group["Key"].obj ?: return none
        if ("Fgam" !in key) return none
        val fields = basketballFields.filter { it in key }
        var labels = emptyList<String>()
        val players = group["Values"].arr.orEmpty().mapNotNull { row ->
            val name = row["Name"].str?.trim().orEmpty()
            if (name.isEmpty() || name.lowercase() == "team") return@mapNotNull null
            val line = BoxScore.sidearmColumns(fields.map { f -> f to row[f].str.orEmpty().trim() })
            if (labels.isEmpty()) labels = line.map { it.first }
            BoxScore.PlayerLine(row["Uni"].str.orEmpty().trim(), BoxScore.displayName(name),
                row["Position"].str?.trim() == "*", line.toMap())
        }
        return labels to players
    }

    /** "#14 Rocky Mountain College" / "No. 4 Montana Tech" → bare school name. */
    fun cleanName(raw: String) = raw.replace(Regex("^\\s*(#\\d+|No\\.\\s*\\d+)\\s+"), "").trim()

    private val feedDate = DateTimeFormatter.ofPattern("M/d/yyyy")

    /** The school's game.json always holds its latest game, so make sure it is
     *  this one (same day ±36 h) and oriented the same way; flips home/away
     *  when the stat crew has them the other way round. */
    fun stats(stats: LiveGameStats, matching: Game): LiveGameStats? {
        val raw = stats.gameDate ?: return null
        val day = runCatching { LocalDate.parse(raw.trim(), feedDate) }.getOrNull() ?: return null
        val gameDay = matching.date.atZone(MOUNTAIN).toLocalDate()
        val delta = Duration.between(gameDay.atStartOfDay(MOUNTAIN), day.atStartOfDay(MOUNTAIN)).abs()
        if (delta.seconds > 36 * 3600) return null

        if (namesMatch(stats.home.name, matching.away.school.name) || namesMatch(stats.away.name, matching.home.school.name)) {
            return stats.copy(
                home = stats.away,
                away = stats.home,
                recentPlays = stats.recentPlays.map { p ->
                    p.copy(
                        isHome = p.isHome?.not(),
                        score = p.score?.split("-")?.reversed()?.joinToString("-"),
                    )
                },
            )
        }
        return stats
    }

    fun namesMatch(a: String, b: String): Boolean {
        fun norm(s: String) = cleanName(s).lowercase()
            .replace("university of ", "")
            .replace(" university", "")
            .replace(" college", "")
            .trim()
        val x = norm(a)
        val y = norm(b)
        if (x.isEmpty() || y.isEmpty()) return false
        return x == y || x.contains(y) || y.contains(x)
    }
}

object SidearmLiveStats {
    /** Known member-school hosts → SIDEARM Stats folder (saves a page fetch). */
    val knownFolders = mapOf(
        "gobattlinbears.com" to "rockymountain",
        "umwbulldogs.com" to "montanawestern",
        "godiggers.com" to "mtech",
        "dsubluehawks.com" to "dickinsonstatend",
        "vcsuvikings.com" to "vcsu",
        "jimmiepride.com" to "uofjamestown",
    )

    fun isSidearmLink(url: String) = sportFolder(url) != null

    fun sportFolder(url: String): String? {
        val path = runCatching { URI(url).path }.getOrNull() ?: return null
        val parts = path.split("/").filter { it.isNotEmpty() }
        val i = parts.indexOfFirst { it.lowercase() == "sidearmstats" }
        if (i < 0 || i + 1 >= parts.size) return null
        return parts[i + 1]
    }

    fun host(url: String): String? =
        runCatching { URI(url).host }.getOrNull()?.lowercase()?.removePrefix("www.")

    /** Reads `window.livestats_foldername` from a school's live-stats page. */
    fun folderName(page: String): String? =
        Regex("livestats_foldername\\s*=\\s*\"([^\"]+)\"").find(page)?.groupValues?.get(1)

    private val folderCache = ConcurrentHashMap<String, String>()

    suspend fun gameJSONURL(statsURL: String): String? {
        val sport = sportFolder(statsURL) ?: return null
        val host = host(statsURL) ?: return null
        val folder = knownFolders[host] ?: folderCache[host] ?: run {
            val page = Http.getText("https://$host/sidearmstats/$sport/summary") ?: return null
            folderName(page)?.also { folderCache[host] = it }
        } ?: return null
        return "https://sidearmstats.com/$folder/$sport/game.json?detail=full"
    }

    /** Fetches the school's current game file and checks it is this game. */
    suspend fun fetch(game: Game): LiveGameStats? {
        val link = game.liveStatsURL ?: return null
        val url = gameJSONURL(link) ?: return null
        val text = Http.getText(url, noCache = true) ?: return null
        val stats = LiveStatsParser.parse(text) ?: return null
        return LiveStatsParser.stats(stats, game)
    }
}
