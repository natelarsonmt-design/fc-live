package com.homestandlive.app.data

import com.homestandlive.app.model.StatLine

// PrestoSports box score pages (https://<conference>/sports/<code>/<season>/boxscores/<id>.xml),
// every sport and both page templates. Kotlin twin of Shared/PrestoBoxscore.swift.
//
//  - Line score: the first table whose header is a corner cell, period columns
//    (1, 2, OT, ...) and a total (T, Final, R); columns after the total
//    (baseball's H and E) become team-stat rows.
//  - Player tables: a header whose name column is Player, Hitters, Pitchers,
//    Goalies, Passing, Rushing, ... The team comes from the caption, from a
//    header row naming the team (football's defense table) or, failing both,
//    from the order the tables appear (visitor, then home).
//  - Team tab: "Visitor | Statistic | Home" tables and per-team tables with a
//    TOTAL column (soccer's shots, saves, corners, fouls); else the first
//    player table's totals rows (baseball's batting line).
// Pages print some tables twice; repeats are skipped.

object PrestoBoxscoreParser {
    private val opts = setOf(RegexOption.DOT_MATCHES_ALL, RegexOption.IGNORE_CASE)
    private val innerTable = Regex("<table[^>]*>((?:(?!<table).)*?)</table>", opts)
    private val cellRe = Regex("<(t[hd])(\\s[^>]*)?>(.*?)</t[hd]>", opts)
    private val rowSplit = Regex("<tr", RegexOption.IGNORE_CASE)
    private val lineBreak = Regex("<br\\s*/?>", RegexOption.IGNORE_CASE)
    private val period = Regex("^(\\d{1,2}|OT\\d*|\\d?OT|SO)$", RegexOption.IGNORE_CASE)
    private val colspan = Regex("colspan=\"?(\\d+)", RegexOption.IGNORE_CASE)
    private val scopeRe = Regex("scope=\"([^\"]+)\"", RegexOption.IGNORE_CASE)
    private val captionRe = Regex("<caption[^>]*>(.*?)</caption>", opts)
    private val playerNameRe = Regex("class=\"player-name[^\"]*\"[^>]*>(.*?)</(a|span)>", opts)
    private val hiddenSpans = Regex("<span[^>]*(class=\"(uniform|position)[^\"]*\"|visually-hidden)[^>]*>.*?</span>", opts)
    private val trailingParen = Regex("\\(([^()]*)\\)\\s*\\*?$")

    /** Name-column heading → the Players tab's group title. */
    private val nameColumns = mapOf(
        "player" to "Players", "players" to "Players",
        "hitters" to "Batting", "batters" to "Batting", "batting" to "Batting",
        "pitchers" to "Pitching", "pitching" to "Pitching",
        "goalies" to "Goalkeeping", "goalkeepers" to "Goalkeeping", "goalkeeping" to "Goalkeeping",
        "passing" to "Passing", "rushing" to "Rushing", "receiving" to "Receiving",
        "kicking" to "Kicking", "punting" to "Punting", "kickoffs" to "Kickoffs",
        "kickoff returns" to "Kickoff Returns", "punt returns" to "Punt Returns",
        "interception returns" to "Interception Returns", "fumbles" to "Fumbles",
        "field goals" to "Field Goals", "defense" to "Defense", "defensive statistics" to "Defense",
        "fielding" to "Fielding",
    )

    private class Cell(val text: String, val html: String, val header: Boolean, val attrs: String) {
        val span = colspan.find(attrs)?.groupValues?.get(1)?.toIntOrNull()?.coerceIn(1, 30) ?: 1
        val scope = scopeRe.find(attrs)?.groupValues?.get(1)?.lowercase().orEmpty()
    }

    private class Row(val attrs: String, val cells: List<Cell>)

    private class Line(
        val headers: List<String>,
        val rows: List<BoxScore.LineRow>,
        val extras: List<Pair<String, List<String>>>,
    )

    fun parse(html: String): BoxScore? {
        val tables = innerTable.findAll(html).map { it.groupValues[1] }.toList()
        val line = lineScore(tables) ?: return null
        val names = line.rows.map { it.name }
        val groups = playerGroups(tables, names)
        val teams = names.mapIndexed { i, name -> team(name, groups[i]) }
        var comparison = comparison(tables, names)
        if (comparison.isEmpty()) comparison = groupTotals(groups)
        val extras = line.extras.map { (label, v) -> StatLine(BoxScore.prettyLabel(label), v[0], v[1]) }
        comparison = (comparison + extras).distinctBy { it.label }
        return BoxScore(line.headers, line.rows, teams, comparison)
    }

    // MARK: rows and cells

    private fun rows(table: String): List<Row> = table.split(rowSplit).drop(1).map { chunk ->
        Row(chunk.substringBefore(">"), cellRe.findAll(chunk).map { m ->
            Cell(stripTags(m.groupValues[3].replace(lineBreak, " ")), m.groupValues[3],
                m.groupValues[1].equals("th", ignoreCase = true), m.groupValues[2])
        }.toList())
    }.filter { it.cells.isNotEmpty() }

    /** One entry per grid column: a cell spanning two columns appears twice. */
    private fun expand(cells: List<Cell>): List<Cell> = cells.flatMap { c -> List(c.span) { c } }

    private fun isHeaderRow(r: Row) = r.cells.all { it.header } && r.cells.none { it.scope == "row" || it.scope == "rowgroup" }

    private fun norm(s: String) = s.lowercase().filter { it.isLetterOrDigit() }

    /** "Dordt (IA) (9-2, 10-1)" → "Dordt (IA)". */
    private fun cleanTeam(s: String) = s.replace(Regex("\\(\\d+-\\d+[^)]*\\)"), "").replace(Regex("^#\\d+\\s+"), "").trim()

    /** 0 = visitor, 1 = home: the text is that team's name (or starts with it). */
    private fun teamIndex(text: String, names: List<String>, exact: Boolean): Int? {
        val t = norm(cleanTeam(text))
        if (t.isEmpty()) return null
        return names.indices.firstOrNull { i ->
            val n = norm(names[i])
            n.isNotEmpty() && (t == n || (!exact && t.startsWith(n)))
        }
    }

    private fun firstLine(html: String) = stripTags(html.split(lineBreak).first())

    // MARK: line score

    private fun lineScore(tables: List<String>): Line? {
        for (table in tables) {
            val rs = rows(table)
            val headIndex = rs.indexOfFirst { it.cells.size >= 3 && it.cells.all { c -> c.header } }
            if (headIndex < 0) continue
            val labels = expand(rs[headIndex].cells).map { it.text }
            val first = labels[0].lowercase()
            if (listOf("shots", "saves", "corner", "fouls").any { first.startsWith(it) }) continue
            val periods = labels.indices.filter { it > 0 && period.matches(labels[it]) }
            val total = labels.indices.firstOrNull { i ->
                val l = labels[i].lowercase()
                i > 0 && i !in periods && (l in setOf("t", "final", "r", "total", "f") || l.startsWith("t "))
            } ?: continue
            if (periods.isEmpty() || periods.any { it > total }) continue
            val data = rs.drop(headIndex + 1).filter { it.cells.size >= 3 }.map { expand(it.cells) }
                .filter { it.size == labels.size && it[0].text.any(Char::isLetter) }
            if (data.size != 2) continue
            return Line(
                headers = periods.map { labels[it] },
                rows = data.map { c -> BoxScore.LineRow(cleanTeam(c[0].text), periods.map { c[it].text }, c[total].text) },
                extras = (total + 1 until labels.size).map { i -> labels[i] to data.map { it[i].text } },
            )
        }
        return null
    }

    // MARK: player tables

    private fun playerName(html: String): String {
        val full = stripTags(html.replace(hiddenSpans, ""))
        var name = playerNameRe.find(html)?.groupValues?.get(1)?.let(::stripTags) ?: full.removeSuffix("*").trim()
        trailingParen.find(full)?.let { p -> if (!name.contains(p.value.trimEnd('*', ' '))) name += " " + p.value.trimEnd('*', ' ') }
        return name.trim()
    }

    private fun spanText(html: String, cls: String): String =
        Regex("class=\"$cls[^\"]*\"[^>]*>(.*?)</span>", opts).find(html)?.groupValues?.get(1)
            ?.let(::stripTags)?.trimEnd('-', ' ')?.trim().orEmpty()

    private fun playerGroups(tables: List<String>, names: List<String>): List<List<BoxScore.PlayerGroup>> {
        val out = listOf(mutableListOf<BoxScore.PlayerGroup>(), mutableListOf())
        val unnamed = mutableMapOf<String, Int>()  // title → tables seen with no team named
        for (table in tables) {
            val captionTeam = captionRe.find(table)?.let { teamIndex(stripTags(it.groupValues[1]), names, exact = false) }
            var title: String? = null
            var team: Int? = captionTeam
            var cols: List<String>? = null
            var nameIndex = 0
            var numberIndex = -1
            var starter: Boolean? = null
            var pending: String? = null
            var players = mutableListOf<BoxScore.PlayerLine>()
            var totals: Map<String, String>? = null

            fun flush() {
                val t = title
                val side = team
                val c = cols
                if (t != null && side != null && c != null && (players.isNotEmpty() || totals != null) &&
                    out[side].none { it.title == t }
                ) {
                    val labels = c.filterIndexed { i, l -> i != nameIndex && i != numberIndex && l.isNotEmpty() && l != c[nameIndex] }.distinct()
                    out[side].add(group(t, labels, players, totals.orEmpty()))
                }
                players = mutableListOf()
                totals = null
            }

            for (r in rows(table)) {
                if (r.cells.any { it.scope == "colgroup" }) continue
                if (isHeaderRow(r)) {
                    if (r.cells.size == 1) {
                        pending = nameColumns[r.cells[0].text.lowercase()] ?: pending
                        continue
                    }
                    flush()
                    val labels = expand(r.cells).map { it.text }
                    numberIndex = if (labels[0].lowercase() in setOf("#", "no", "no.")) 0 else -1
                    nameIndex = if (numberIndex == 0) 1 else 0
                    val head = labels.getOrElse(nameIndex) { "" }
                    val headTeam = teamIndex(head, names, exact = true)
                    title = nameColumns[head.lowercase()] ?: if (headTeam != null) pending else null
                    if (title == null) {
                        cols = null
                        break
                    }
                    if (headTeam != null) {
                        team = headTeam
                    } else if (captionTeam == null) {
                        val n = unnamed[title!!] ?: 0
                        unnamed[title!!] = n + 1
                        team = if (n < 2) n else null
                    }
                    cols = labels
                    starter = null
                    continue
                }
                val c = cols ?: continue
                val cells = expand(r.cells)
                if (r.attrs.contains("group-head") ||
                    r.cells.any { it.scope == "rowgroup" && Regex("^(starters?|reserves?|bench)$", RegexOption.IGNORE_CASE).matches(it.text) }
                ) {
                    val t = r.cells[0].text.lowercase()
                    if (t.startsWith("starter")) starter = true
                    else if (t.startsWith("reserve") || t.startsWith("bench")) starter = false
                    continue
                }
                if (cells.size < c.size) continue
                fun values() = c.indices
                    .filter { i -> i != nameIndex && i != numberIndex && c[i].isNotEmpty() && c[i] != c[nameIndex] }
                    .map { i -> c[i] to cells[i].text }
                val firstText = cells.getOrElse(nameIndex) { cells[0] }.text
                if (r.attrs.contains("totals") || Regex("^(team )?totals?$", RegexOption.IGNORE_CASE).matches(firstText) ||
                    Regex("^totals?$", RegexOption.IGNORE_CASE).matches(cells[0].text)
                ) {
                    if (totals == null) totals = values().toMap()
                    continue
                }
                val cell = cells[nameIndex]
                val name = playerName(cell.html)
                val number = spanText(cell.html, "uniform").ifEmpty {
                    if (numberIndex >= 0) cells[numberIndex].text else spanText(cell.html, "position")
                }
                if (name.isEmpty() || name.lowercase() in setOf("team", "tm") || number.uppercase() == "TM") continue
                val isStarter = starter ?: (cell.html.contains("(starter)", ignoreCase = true) ||
                    cell.html.contains("aria-hidden=\"true\">*</span>"))
                players.add(BoxScore.PlayerLine(number, BoxScore.displayName(name), isStarter, values().toMap()))
            }
            flush()
        }
        return out
    }

    /** Basketball keeps SIDEARM's column names (FG, 3PT, A, ORB-DRB). */
    private fun group(title: String, labels: List<String>, players: List<BoxScore.PlayerLine>, totals: Map<String, String>): BoxScore.PlayerGroup {
        if ("FGM-A" !in labels) return BoxScore.PlayerGroup(title, labels, players, totals)
        fun renamed(values: Map<String, String>) = BoxScore.sidearmColumns(labels.map { it to values[it].orEmpty() })
        return BoxScore.PlayerGroup(
            title,
            renamed(emptyMap()).map { it.first },
            players.map { p -> p.copy(values = renamed(p.values).toMap()) },
            if (totals.isEmpty()) totals else renamed(totals).toMap(),
        )
    }

    private val skipped = setOf("MIN", "GS", "##")

    /** The team's Team-tab totals come from a basketball box (as on SIDEARM). */
    private fun team(name: String, groups: List<BoxScore.PlayerGroup>): BoxScore.TeamTotals {
        val box = groups.firstOrNull { "FG" in it.labels }
        val labels = box?.labels.orEmpty().filter { it.uppercase() !in skipped && box!!.totals[it].orEmpty().isNotEmpty() }
        val top = box?.players
            ?.maxByOrNull { it.values["PTS"]?.toIntOrNull() ?: -1 }
            ?.takeIf { (it.values["PTS"]?.toIntOrNull() ?: 0) > 0 }
            ?.let { p -> "${p.name} — ${p.values["PTS"]} PTS" + (p.values["REB"]?.takeIf { it.isNotEmpty() }?.let { ", $it REB" } ?: "") }
        return BoxScore.TeamTotals(
            name = name,
            labels = labels,
            values = labels.associateWith { box!!.totals[it].orEmpty() },
            topScorer = top,
            players = box?.players.orEmpty(),
            playerLabels = box?.labels.orEmpty(),
            groups = groups,
        )
    }

    // MARK: team comparisons

    /** "FIRST DOWNS" → "First Downs", "PUNTS: Number-Yards" → "Punts: Number-Yards". */
    private fun titleCase(s: String): String {
        val small = setOf("of", "in", "the", "and", "per")
        return s.split(" ").mapIndexed { i, w ->
            if (w.count(Char::isLetter) < 2 || w.any(Char::isLowerCase)) w
            else w.lowercase().let { lw -> if (i > 0 && lw in small) lw else lw.replaceFirstChar(Char::uppercaseChar) }
        }.joinToString(" ")
    }

    private fun comparison(tables: List<String>, names: List<String>): List<StatLine> {
        val out = mutableListOf<StatLine>()
        for (table in tables) {
            val rs = rows(table)
            val head = rs.firstOrNull { it.cells.size >= 3 && it.cells.all { c -> c.header } } ?: continue
            val labels = head.cells.map { it.text }
            if (labels.size == 3) {
                val teamCols = (0..2).filter { teamIndex(labels[it], names, exact = true) != null }
                if (teamCols.size == 2) {
                    val labelCol = (0..2).first { it !in teamCols }
                    val awayCol = teamCols.first { teamIndex(labels[it], names, exact = true) == 0 }
                    val homeCol = teamCols.first { it != awayCol }
                    val body = rs.filter { it !== head && it.cells.size == 3 }
                    val marked = body.any { it.cells[labelCol].attrs.contains("totals") }
                    for (r in body) {
                        if (marked && !r.cells[labelCol].attrs.contains("totals")) continue
                        val label = titleCase(firstLine(r.cells[labelCol].html))
                        if (label.isEmpty()) continue
                        out.add(StatLine(label, firstLine(r.cells[awayCol].html), firstLine(r.cells[homeCol].html)))
                    }
                    continue
                }
            }
            if (labels.last().equals("total", ignoreCase = true) && labels[0].isNotEmpty()) {
                val body = rs.filter { it !== head && it.cells.size == labels.size }
                val away = body.firstOrNull { teamIndex(it.cells[0].text, names, exact = true) == 0 }
                val home = body.firstOrNull { teamIndex(it.cells[0].text, names, exact = true) == 1 }
                if (away != null && home != null) out.add(StatLine(titleCase(labels[0]), away.cells.last().text, home.cells.last().text))
            }
        }
        return out.distinctBy { it.label }
    }

    /** No team table on the page: the first player table's totals (batting). */
    private fun groupTotals(groups: List<List<BoxScore.PlayerGroup>>): List<StatLine> {
        val away = groups[0].firstOrNull { it.totals.isNotEmpty() } ?: return emptyList()
        val home = groups[1].firstOrNull { it.title == away.title && it.totals.isNotEmpty() } ?: return emptyList()
        return away.labels.mapNotNull { label ->
            val a = away.totals[label].orEmpty()
            val h = home.totals[label].orEmpty()
            if (a.isEmpty() && h.isEmpty()) null else StatLine(BoxScore.prettyLabel(label), a, h)
        }
    }
}
