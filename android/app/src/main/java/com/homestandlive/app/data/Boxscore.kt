package com.homestandlive.app.data

import com.homestandlive.app.model.StatLine

// Kotlin port of Shared/Boxscore.swift: reads fcsports.org boxscore.aspx
// pages. Each team has a stats table captioned "<Team> - Team Statistics"
// whose <tfoot> Totals row carries data-label cells (FG, 3PT, REB, PTS, ...).

data class BoxScore(
    val periodHeaders: List<String>,
    val lineRows: List<LineRow>,
    val teams: List<TeamTotals>,
    /** Away-vs-home rows printed on the page, visitor first (PrestoSports
     *  "Team Statistics" tables); used when the teams have no totals row. */
    val comparison: List<StatLine> = emptyList(),
) {
    data class TeamTotals(
        val name: String,
        val labels: List<String>,
        val values: Map<String, String>,
        val topScorer: String?,
        /** Each player's line, page order (starters first). */
        val players: List<PlayerLine> = emptyList(),
        /** The players' columns, page order (MIN, FG, 3PT, ..., PTS). */
        val playerLabels: List<String> = emptyList(),
        /** Every player table, page order (Passing, Rushing, ...; Batting,
         *  Pitching; Players and Goalkeeping). Empty: one group from players. */
        val groups: List<PlayerGroup> = emptyList(),
    ) {
        /** Players-tab columns: basketball's key numbers first. */
        val playerColumns: List<String> get() = columnOrder(playerLabels)

        /** The Players tab's tables for this team. */
        val playerGroups: List<PlayerGroup>
            get() = groups.ifEmpty {
                if (players.isEmpty()) emptyList() else listOf(PlayerGroup("Players", playerLabels, players, values))
            }
    }

    /** One player table: a title, its columns and each player's line. */
    data class PlayerGroup(
        val title: String,
        val labels: List<String>,
        val players: List<PlayerLine>,
        val totals: Map<String, String> = emptyMap(),
    ) {
        val columns: List<String> get() = columnOrder(labels)
    }

    data class PlayerLine(val number: String, val name: String, val starter: Boolean, val values: Map<String, String>)

    data class LineRow(val name: String, val periods: List<String>, val total: String)

    fun team(matching: String): TeamTotals? {
        val n = matching.lowercase().trim()
        return teams.firstOrNull {
            val t = it.name.lowercase()
            t == n || t.contains(n) || n.contains(t)
        }
    }

    /** Away and home sections: by name when the page uses the schedule's names,
     *  else page order (SIDEARM and PrestoSports both print the visitor first). */
    fun pair(awayName: String, homeName: String): Pair<TeamTotals, TeamTotals>? {
        val a = team(awayName)
        val h = team(homeName)
        if (teams.size != 2) return if (a != null && h != null && a !== h) a to h else null
        val swapped = (a === teams[1] && h !== teams[1]) || (h === teams[0] && a !== teams[0])
        return if (swapped) teams[1] to teams[0] else teams[0] to teams[1]
    }

    fun statLines(awayName: String, homeName: String): List<StatLine> {
        val (away, home) = pair(awayName, homeName) ?: return comparison
        val totals = away.labels.mapNotNull { label ->
            val a = away.values[label] ?: return@mapNotNull null
            val h = home.values[label] ?: return@mapNotNull null
            StatLine(prettyLabel(label), a, h)
        }
        if (totals.isNotEmpty()) return totals
        val swapped = teams.size == 2 && away === teams[1]
        return if (swapped) comparison.map { StatLine(it.label, it.home, it.away) } else comparison
    }

    companion object {
        /** Basketball's key numbers first; other sports keep the page order. */
        fun columnOrder(labels: List<String>): List<String> {
            if ("FG" !in labels) return labels
            val order = listOf("MIN", "PTS", "REB", "A", "FG", "3PT", "FT", "ORB-DRB", "STL", "BLK", "TO", "PF")
            return labels.sortedBy { order.indexOf(it).let { i -> if (i < 0) order.size else i } }
        }

        /** PrestoSports and live-stats column names → the SIDEARM box score's,
         *  so every game's tabs read the same. */
        private val sidearmNames = mapOf(
            "FGM-A" to "FG", "3PM-A" to "3PT", "FTM-A" to "FT", "AST" to "A",
            "MINUTES" to "MIN", "POINTS" to "PTS", "FGAM" to "FG", "TPAM" to "3PT", "FTMA" to "FT",
            "TOTALREBOUNDS" to "REB", "ASSISTS" to "A", "STEALS" to "STL", "BLOCKS" to "BLK",
            "TURNOVERS" to "TO", "PERSONALFOULS" to "PF",
        )
        private val offensive = setOf("OREB", "OFFENSIVEREBOUNDS")
        private val defensive = setOf("DREB", "DEFENSIVEREBOUNDS")

        /** Renames columns to SIDEARM's and folds offensive + defensive
         *  rebounds into one "ORB-DRB" column, keeping the page order. */
        fun sidearmColumns(pairs: List<Pair<String, String>>): List<Pair<String, String>> {
            val off = pairs.firstOrNull { it.first.uppercase() in offensive }?.second
            val def = pairs.firstOrNull { it.first.uppercase() in defensive }?.second
            return pairs.mapNotNull { (label, value) ->
                val key = label.uppercase()
                when {
                    key in offensive -> if (def != null) "ORB-DRB" to (if (off.isNullOrEmpty() && def.isEmpty()) "" else "${off.orEmpty()}-$def") else label to value
                    key in defensive -> if (off != null) null else label to value
                    else -> (sidearmNames[key] ?: label) to value
                }
            }
        }

        /** "M. JOURDAN" → "M. Jourdan"; mixed-case names stay as they are. */
        fun displayName(raw: String): String {
            val name = raw.trim()
            if (name.any { it.isLowerCase() }) return name
            return name.lowercase().split(" ").joinToString(" ") { w ->
                w.split("-").joinToString("-") { it.replaceFirstChar(Char::uppercaseChar) }
            }.replace(Regex("\\bMc(\\w)")) { "Mc" + it.groupValues[1].uppercase() }
                .replace(Regex("\\bO'(\\w)")) { "O'" + it.groupValues[1].uppercase() }
        }

        /** Column heading on the Players tab. */
        fun shortLabel(raw: String): String = when (raw.uppercase()) {
            "A" -> "AST"
            "ORB-DRB" -> "O-D"
            else -> raw
        }

        fun prettyLabel(raw: String): String = when (raw.uppercase()) {
            "FG", "FGM-FGA" -> "Field Goals"
            "3PT", "3FGM-3FGA" -> "3-Pointers"
            "FT", "FTM-FTA" -> "Free Throws"
            "REB" -> "Rebounds"
            "ORB-DRB" -> "Off-Def Rebounds"
            "A" -> "Assists"
            "TO" -> "Turnovers"
            "STL" -> "Steals"
            "BLK" -> "Blocks"
            "PF" -> "Fouls"
            "PTS" -> "Points"
            "AB" -> "At Bats"
            "R" -> "Runs"
            "H" -> "Hits"
            "BB" -> "Walks"
            "SO" -> "Strikeouts"
            "LOB" -> "Left on Base"
            "K" -> "Kills"
            "E" -> "Errors"
            "TA" -> "Attempts"
            "SA" -> "Service Aces"
            "DIG" -> "Digs"
            "BS" -> "Block Solos"
            "BA" -> "Block Assists"
            else -> raw
        }
    }
}

object BoxscoreParser {
    private val skippedLabels = setOf("MIN", "GS", "##")
    private val opts = setOf(RegexOption.DOT_MATCHES_ALL, RegexOption.IGNORE_CASE)

    private fun re(pattern: String) = Regex(pattern, opts)
    private fun firstGroup(text: String, pattern: String): String? = re(pattern).find(text)?.groupValues?.get(1)
    private fun groups(text: String, pattern: String): List<List<String>> =
        re(pattern).findAll(text).map { it.groupValues.drop(1) }.toList()

    /** A SIDEARM boxscore.aspx page or a PrestoSports /boxscores/ page. */
    fun parse(html: String): BoxScore? {
        val teams = parseTeams(html)
        val (headers, rows) = parseLineScore(html)
        if (teams.isEmpty() && rows.isEmpty()) return parsePresto(html)
        return BoxScore(headers, rows, categoryGroups(html, teams))
    }

    /** Tables captioned "<Team> - <Category>" (Passing, Rushing, Batting,
     *  Pitching, ...) become extra player groups for that team. */
    private val notCategories = listOf("team statistics", "box score", "play by play", "scoring", "summary", "score by")

    private fun categoryGroups(html: String, teams: List<BoxScore.TeamTotals>): List<BoxScore.TeamTotals> {
        val captions = re("<caption[^>]*>\\s*([^<]+?)\\s+-\\s+([^<]+?)\\s*</caption>(.*?)</table>").findAll(html)
        val extra = LinkedHashMap<String, MutableList<BoxScore.PlayerGroup>>()
        for (m in captions) {
            val team = stripTags(m.groupValues[1])
            val title = stripTags(m.groupValues[2])
            if (team.lowercase().startsWith("play by play") || notCategories.any { title.lowercase().contains(it) }) continue
            val group = categoryGroup(title, m.groupValues[3]) ?: continue
            val list = extra.getOrPut(team) { mutableListOf() }
            if (list.none { it.title == group.title }) list.add(group)
        }
        if (extra.isEmpty()) return teams
        val out = teams.map { t ->
            val more = extra.remove(t.name) ?: return@map t
            t.copy(groups = t.playerGroups + more)
        }.toMutableList()
        extra.forEach { (name, groups) -> out.add(BoxScore.TeamTotals(name, emptyList(), emptyMap(), null, groups = groups)) }
        return out
    }

    private fun categoryGroup(title: String, table: String): BoxScore.PlayerGroup? {
        val heads = firstGroup(table, "<thead>(.*?)</thead>")?.let { thead ->
            groups(thead, "<th[^>]*>(.*?)</th>").map { stripTags(it[0]) }
        } ?: return null
        if (heads.size < 2) return null
        val columns = heads.drop(1)
        val players = mutableListOf<BoxScore.PlayerLine>()
        val labels = mutableListOf<String>()
        val body = firstGroup(table, "<tbody>(.*?)</tbody>") ?: table
        for (row in body.split("<tr").drop(1)) {
            val rawName = firstGroup(row, "<th[^>]*>(.*?)</th>") ?: firstGroup(row, "<td[^>]*>(.*?)</td>") ?: continue
            val number = firstGroup(rawName, "<span[^>]*>(.*?)</span>")?.let(::stripTags)?.trimEnd('-', ' ').orEmpty()
            val name = stripTags(rawName.replace(re("<span[^>]*>.*?</span>"), ""))
            if (name.isEmpty() || name.lowercase() in setOf("team", "totals", "total")) continue
            val cells = groups(row, "<td([^>]*)>(.*?)</td>")
            val byLabel = cells.mapNotNull { c ->
                firstGroup(c[0], "data-label=\"([^\"]+)\"")?.let { stripTags(it) to stripTags(c[1]) }
            }
            val values = byLabel.ifEmpty {
                // No data-label: the cells after the name line up with the headings.
                val tds = if (row.contains("<th")) cells else cells.drop(1)
                columns.zip(tds.map { stripTags(it[1]) })
            }
            if (values.isEmpty()) continue
            values.forEach { if (it.first !in labels) labels.add(it.first) }
            players.add(BoxScore.PlayerLine(number, BoxScore.displayName(name), false, values.toMap()))
        }
        if (players.isEmpty()) return null
        val totals = firstGroup(table, "<tfoot>(.*?)</tfoot>")?.let { foot ->
            groups(foot, "data-label=\"([^\"]+)\"[^>]*>(.*?)</td>").associate { stripTags(it[0]) to stripTags(it[1]) }
        }.orEmpty()
        return BoxScore.PlayerGroup(title, labels, players, totals)
    }

    /** PrestoSports pages: see PrestoBoxscoreParser. */
    fun parsePresto(html: String): BoxScore? = PrestoBoxscoreParser.parse(html)

    private fun parseTeams(html: String): List<BoxScore.TeamTotals> {
        val captions = re("<caption[^>]*>\\s*([^<]*?)\\s*-\\s*Team Statistics\\s*</caption>").findAll(html).toList()
        val teams = mutableListOf<BoxScore.TeamTotals>()
        captions.forEachIndexed { index, match ->
            val name = match.groupValues[1].replace("&amp;", "&").trim()
            val start = match.range.first
            val end = if (index + 1 < captions.size) captions[index + 1].range.first else html.length
            val section = html.substring(start, end)
            val totals = totalsRow(section) ?: return@forEachIndexed
            val labels = mutableListOf<String>()
            val values = mutableMapOf<String, String>()
            for ((label, value) in totals) {
                if (label.uppercase() in skippedLabels) continue
                if (label !in values) labels.add(label)
                values[label] = value
            }
            if (labels.isEmpty()) return@forEachIndexed
            val (playerLabels, players) = players(section)
            teams.add(BoxScore.TeamTotals(name, labels, values, topScorer(section), players, playerLabels))
        }
        return teams
    }

    private fun totalsRow(section: String): List<Pair<String, String>>? {
        val tfoot = firstGroup(section, "<tfoot>(.*?)</tfoot>") ?: return null
        val row = firstGroup(tfoot, "<tr[^>]*>(.*?)</tr>") ?: return null
        val pairs = groups(row, "data-label=\"([^\"]+)\"[^>]*>(.*?)</td>")
            .map { stripTags(it[0]) to stripTags(it[1]) }
            .filter { it.second.isNotEmpty() }
        return pairs.ifEmpty { null }
    }

    /** Player rows of a team's table: only tables with a "Player" column
     *  (football's team table lists stat categories as rows instead). */
    private fun players(section: String): Pair<List<String>, List<BoxScore.PlayerLine>> {
        val none = emptyList<String>() to emptyList<BoxScore.PlayerLine>()
        val thead = firstGroup(section, "<thead>(.*?)</thead>") ?: return none
        if (!re(">\\s*Player\\s*</th>").containsMatchIn(thead)) return none
        val tbody = firstGroup(section, "<tbody>(.*?)(</tbody>|<tfoot>)") ?: return none
        val labels = mutableListOf<String>()
        val players = mutableListOf<BoxScore.PlayerLine>()
        for (row in tbody.split("<tr")) {
            val rawName = firstGroup(row, "scope=\"row\"[^>]*>(.*?)</th>") ?: continue
            val number = firstGroup(rawName, "<span[^>]*>(.*?)</span>")?.let(::stripTags).orEmpty()
            val name = stripTags(rawName.replace(re("<span[^>]*>.*?</span>"), ""))
            if (name.isEmpty() || name.lowercase() == "team" || name.lowercase() == "totals") continue
            val values = LinkedHashMap<String, String>()
            for (cell in groups(row, "data-label=\"([^\"]+)\"[^>]*>(.*?)</td>")) {
                val label = stripTags(cell[0])
                if (label.uppercase() == "GS" || label == "##") continue
                values[label] = stripTags(cell[1])
                if (label !in labels) labels.add(label)
            }
            if (values.isEmpty()) continue
            val starter = re("<td[^>]*>\\s*\\*\\s*</td>").containsMatchIn(row)
            players.add(BoxScore.PlayerLine(number, name, starter, values))
        }
        return labels to players
    }

    private fun topScorer(section: String): String? {
        val tbody = firstGroup(section, "<tbody>(.*?)(</tbody>|<tfoot>)") ?: return null
        var bestName: String? = null
        var bestPts = -1
        var bestReb: String? = null
        for (row in tbody.split("<tr")) {
            val rawName = firstGroup(row, "scope=\"row\"[^>]*>(.*?)</th>") ?: continue
            val name = stripTags(rawName.replace(re("<span[^>]*>.*?</span>"), ""))
            if (name.isEmpty() || name.lowercase() == "team" || name.lowercase() == "totals") continue
            val pts = firstGroup(row, "data-label=\"PTS\"[^>]*>(.*?)</td>")?.let { stripTags(it).toIntOrNull() } ?: continue
            if (bestName == null || pts > bestPts) {
                bestName = name
                bestPts = pts
                bestReb = firstGroup(row, "data-label=\"REB\"[^>]*>(.*?)</td>")?.let(::stripTags)
            }
        }
        if (bestName == null || bestPts <= 0) return null
        var line = "$bestName — $bestPts PTS"
        if (!bestReb.isNullOrEmpty()) line += ", $bestReb REB"
        return line
    }

    private fun parseLineScore(html: String): Pair<List<String>, List<BoxScore.LineRow>> {
        val table = firstGroup(html, "<caption[^>]*>\\s*Team Score[^<]*</caption>(.*?)</table>")
            ?: return emptyList<String>() to emptyList()

        val headers = mutableListOf<String>()
        firstGroup(table, "<thead>(.*?)</thead>")?.let { thead ->
            for (cell in groups(thead, "<th[^>]*>(.*?)</th>")) {
                val text = stripTags(cell[0])
                if (text.length <= 3 && (text.any { it.isDigit() } || text.startsWith("OT"))) headers.add(text)
            }
        }

        val rows = mutableListOf<BoxScore.LineRow>()
        firstGroup(table, "<tbody>(.*?)</tbody>")?.let { tbody ->
            for (chunk in tbody.split("<tr")) {
                val name = firstGroup(chunk, "scope=\"row\"[^>]*>(.*?)</th>")?.let(::stripTags)
                if (name.isNullOrEmpty()) continue
                val periods = mutableListOf<String>()
                var total = ""
                for (cell in groups(chunk, "<td class=\"([^\"]*)\"[^>]*>(.*?)</td>")) {
                    val classes = cell[0]
                    val text = stripTags(cell[1])
                    if (!classes.contains("text-right")) continue
                    if (classes.contains("text-bold")) total = text
                    else if (!classes.contains("hide-on-small-down")) periods.add(text)
                }
                if (total.isEmpty() && periods.isEmpty()) continue
                rows.add(BoxScore.LineRow(name, periods, total))
            }
        }
        return headers to rows
    }
}
