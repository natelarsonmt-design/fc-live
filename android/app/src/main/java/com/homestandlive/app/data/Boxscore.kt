package com.homestandlive.app.data

import com.homestandlive.app.model.StatLine

// Kotlin port of Shared/Boxscore.swift: reads fcsports.org boxscore.aspx
// pages. Each team has a stats table captioned "<Team> - Team Statistics"
// whose <tfoot> Totals row carries data-label cells (FG, 3PT, REB, PTS, ...).

data class BoxScore(
    val periodHeaders: List<String>,
    val lineRows: List<LineRow>,
    val teams: List<TeamTotals>,
) {
    data class TeamTotals(
        val name: String,
        val labels: List<String>,
        val values: Map<String, String>,
        val topScorer: String?,
    )

    data class LineRow(val name: String, val periods: List<String>, val total: String)

    fun team(matching: String): TeamTotals? {
        val n = matching.lowercase().trim()
        return teams.firstOrNull {
            val t = it.name.lowercase()
            t == n || t.contains(n) || n.contains(t)
        }
    }

    fun statLines(awayName: String, homeName: String): List<StatLine> {
        val away = team(awayName) ?: return emptyList()
        val home = team(homeName) ?: return emptyList()
        return away.labels.mapNotNull { label ->
            val a = away.values[label] ?: return@mapNotNull null
            val h = home.values[label] ?: return@mapNotNull null
            StatLine(prettyLabel(label), a, h)
        }
    }

    companion object {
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

    fun parse(html: String): BoxScore? {
        val teams = parseTeams(html)
        val (headers, rows) = parseLineScore(html)
        if (teams.isEmpty() && rows.isEmpty()) return null
        return BoxScore(headers, rows, teams)
    }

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
            teams.add(BoxScore.TeamTotals(name, labels, values, topScorer(section)))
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
