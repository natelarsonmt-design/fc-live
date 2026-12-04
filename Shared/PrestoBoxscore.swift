import Foundation

// MARK: - PrestoSports box scores
//
// https://<conference>/sports/<code>/<season>/boxscores/<id>.xml pages, every
// sport and both page templates. Swift twin of android/.../PrestoBoxscore.kt.
//
//  - Line score: the first table whose header is a corner cell, period columns
//    (1, 2, OT, …) and a total (T, Final, R); columns after the total
//    (baseball's H and E) become team-stat rows.
//  - Player tables: a header whose name column is Player, Hitters, Pitchers,
//    Goalies, Passing, Rushing, … The team comes from the caption, from a
//    header row naming the team (football's defense table) or, failing both,
//    from the order the tables appear (visitor, then home).
//  - Team tab: "Visitor | Statistic | Home" tables and per-team tables with a
//    TOTAL column (soccer's shots, saves, corners, fouls); else the first
//    player table's totals rows (baseball's batting line).
// Pages print some tables twice; repeats are skipped.

enum PrestoBoxscoreParser {

    /// Name-column heading → the Players tab's group title.
    private static let nameColumns: [String: String] = [
        "player": "Players", "players": "Players",
        "hitters": "Batting", "batters": "Batting", "batting": "Batting",
        "pitchers": "Pitching", "pitching": "Pitching",
        "goalies": "Goalkeeping", "goalkeepers": "Goalkeeping", "goalkeeping": "Goalkeeping",
        "passing": "Passing", "rushing": "Rushing", "receiving": "Receiving",
        "kicking": "Kicking", "punting": "Punting", "kickoffs": "Kickoffs",
        "kickoff returns": "Kickoff Returns", "punt returns": "Punt Returns",
        "interception returns": "Interception Returns", "fumbles": "Fumbles",
        "field goals": "Field Goals", "defense": "Defense", "defensive statistics": "Defense",
        "fielding": "Fielding",
    ]

    private struct Cell {
        var text: String
        var html: String
        var header: Bool
        var attrs: String
        var span: Int {
            let n = Int(PrestoBoxscoreParser.match(attrs, "colspan=\"?(\\d+)")?[0] ?? "") ?? 1
            return min(max(n, 1), 30)
        }
        var scope: String { (PrestoBoxscoreParser.match(attrs, "scope=\"([^\"]+)\"")?[0] ?? "").lowercased() }
    }

    private struct Row {
        var attrs: String
        var cells: [Cell]
    }

    private struct Line {
        var headers: [String]
        var rows: [BoxScore.LineRow]
        var extras: [(String, [String])]
    }

    static func parse(html: String) -> BoxScore? {
        let tables = all(html, "<table[^>]*>((?:(?!<table).)*?)</table>").map { $0[0] }
        guard let line = lineScore(tables) else { return nil }
        let names = line.rows.map(\.name)
        let groups = playerGroups(tables, names: names)
        let teams = names.indices.map { team(names[$0], groups: groups[$0]) }
        var lines = comparison(tables, names: names)
        if lines.isEmpty { lines = groupTotals(groups) }
        lines += line.extras.map { StatLine(label: BoxScore.prettyLabel($0.0), away: $0.1[0], home: $0.1[1]) }
        var seen = Set<String>()
        lines = lines.filter { seen.insert($0.label).inserted }
        return BoxScore(periodHeaders: line.headers, lineRows: line.rows, teams: teams, comparison: lines)
    }

    // MARK: rows and cells

    private static func rows(_ table: String) -> [Row] {
        table.components(separatedBy: "<tr").dropFirst().compactMap { chunk -> Row? in
            let attrs = chunk.components(separatedBy: ">").first ?? ""
            let cells = all(chunk, "<(t[hd])(\\s[^>]*)?>(.*?)</t[hd]>").map { m in
                Cell(text: stripTags(m[2].replacingOccurrences(of: "<br\\s*/?>", with: " ",
                                                               options: [.regularExpression, .caseInsensitive])),
                     html: m[2], header: m[0].lowercased() == "th", attrs: m[1])
            }
            return cells.isEmpty ? nil : Row(attrs: attrs, cells: cells)
        }
    }

    /// One entry per grid column: a cell spanning two columns appears twice.
    private static func expand(_ cells: [Cell]) -> [Cell] {
        cells.flatMap { c in Array(repeating: c, count: c.span) }
    }

    private static func isHeaderRow(_ r: Row) -> Bool {
        r.cells.allSatisfy(\.header) && !r.cells.contains { $0.scope == "row" || $0.scope == "rowgroup" }
    }

    private static func norm(_ s: String) -> String {
        String(s.lowercased().filter { $0.isLetter || $0.isNumber })
    }

    /// "Dordt (IA) (9-2, 10-1)" → "Dordt (IA)".
    private static func cleanTeam(_ s: String) -> String {
        s.replacingOccurrences(of: "\\(\\d+-\\d+[^)]*\\)", with: "", options: .regularExpression)
            .replacingOccurrences(of: "^#\\d+\\s+", with: "", options: .regularExpression)
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// 0 = visitor, 1 = home: the text is that team's name (or starts with it).
    private static func teamIndex(_ text: String, _ names: [String], exact: Bool) -> Int? {
        let t = norm(cleanTeam(text))
        guard !t.isEmpty else { return nil }
        return names.indices.first { i in
            let n = norm(names[i])
            return !n.isEmpty && (t == n || (!exact && t.hasPrefix(n)))
        }
    }

    private static func firstLine(_ html: String) -> String {
        let parts = html.components(separatedBy: "<br")
        return stripTags(parts.first ?? html)
    }

    // MARK: line score

    private static func lineScore(_ tables: [String]) -> Line? {
        for table in tables {
            let rs = rows(table)
            guard let headIndex = rs.firstIndex(where: { $0.cells.count >= 3 && $0.cells.allSatisfy(\.header) }) else { continue }
            let labels = expand(rs[headIndex].cells).map(\.text)
            let first = labels[0].lowercased()
            if ["shots", "saves", "corner", "fouls"].contains(where: { first.hasPrefix($0) }) { continue }
            let periods = labels.indices.filter { $0 > 0 && labels[$0].range(of: "^(\\d{1,2}|OT\\d*|\\d?OT|SO)$",
                                                                              options: [.regularExpression, .caseInsensitive]) != nil }
            guard let total = labels.indices.first(where: { i in
                let l = labels[i].lowercased()
                return i > 0 && !periods.contains(i) && (["t", "final", "r", "total", "f"].contains(l) || l.hasPrefix("t "))
            }), !periods.isEmpty, !periods.contains(where: { $0 > total }) else { continue }
            let data = rs[(headIndex + 1)...].filter { $0.cells.count >= 3 }.map { expand($0.cells) }
                .filter { $0.count == labels.count && $0[0].text.contains(where: \.isLetter) }
            guard data.count == 2 else { continue }
            return Line(
                headers: periods.map { labels[$0] },
                rows: data.map { c in
                    BoxScore.LineRow(name: cleanTeam(c[0].text), periods: periods.map { c[$0].text }, total: c[total].text)
                },
                extras: ((total + 1)..<labels.count).map { i in (labels[i], data.map { $0[i].text }) }
            )
        }
        return nil
    }

    // MARK: player tables

    private static func playerName(_ html: String) -> String {
        let full = stripTags(html.replacingOccurrences(
            of: "<span[^>]*(class=\"(uniform|position)[^\"]*\"|visually-hidden)[^>]*>.*?</span>",
            with: "", options: [.regularExpression, .caseInsensitive]))
        var name = match(html, "class=\"player-name[^\"]*\"[^>]*>(.*?)</(a|span)>").map { stripTags($0[0]) }
            ?? full.trimmingCharacters(in: CharacterSet(charactersIn: "* "))
        if let r = full.range(of: "\\(([^()]*)\\)\\s*\\*?$", options: .regularExpression) {
            let paren = String(full[r]).trimmingCharacters(in: CharacterSet(charactersIn: "* "))
            if !name.contains(paren) { name += " " + paren }
        }
        return name.trimmingCharacters(in: .whitespaces)
    }

    private static func spanText(_ html: String, _ cls: String) -> String {
        guard let m = match(html, "class=\"\(cls)[^\"]*\"[^>]*>(.*?)</span>") else { return "" }
        return stripTags(m[0]).trimmingCharacters(in: CharacterSet(charactersIn: "- "))
    }

    private static func playerGroups(_ tables: [String], names: [String]) -> [[BoxScore.PlayerGroup]] {
        var out: [[BoxScore.PlayerGroup]] = [[], []]
        var unnamed: [String: Int] = [:]   // title → tables seen with no team named
        for table in tables {
            let captionTeam = match(table, "<caption[^>]*>(.*?)</caption>").flatMap { teamIndex(stripTags($0[0]), names, exact: false) }
            var title: String?
            var team: Int? = captionTeam
            var cols: [String]?
            var nameIndex = 0
            var numberIndex = -1
            var starter: Bool?
            var pending: String?
            var players: [BoxScore.PlayerLine] = []
            var totals: [String: String]?

            func flush() {
                if let t = title, let side = team, let c = cols, !players.isEmpty || totals != nil,
                   !out[side].contains(where: { $0.title == t }) {
                    var labels: [String] = []
                    for (i, l) in c.enumerated() where i != nameIndex && i != numberIndex && !l.isEmpty && l != c[nameIndex] {
                        if !labels.contains(l) { labels.append(l) }
                    }
                    out[side].append(group(t, labels: labels, players: players, totals: totals ?? [:]))
                }
                players = []
                totals = nil
            }

            rowLoop: for r in rows(table) {
                if r.cells.contains(where: { $0.scope == "colgroup" }) { continue }
                if isHeaderRow(r) {
                    if r.cells.count == 1 {
                        pending = nameColumns[r.cells[0].text.lowercased()] ?? pending
                        continue
                    }
                    flush()
                    let labels = expand(r.cells).map(\.text)
                    numberIndex = ["#", "no", "no."].contains(labels[0].lowercased()) ? 0 : -1
                    nameIndex = numberIndex == 0 ? 1 : 0
                    let head = nameIndex < labels.count ? labels[nameIndex] : ""
                    let headTeam = teamIndex(head, names, exact: true)
                    title = nameColumns[head.lowercased()] ?? (headTeam != nil ? pending : nil)
                    guard let t = title else {
                        cols = nil
                        break rowLoop
                    }
                    if let headTeam {
                        team = headTeam
                    } else if captionTeam == nil {
                        let n = unnamed[t] ?? 0
                        unnamed[t] = n + 1
                        team = n < 2 ? n : nil
                    }
                    cols = labels
                    starter = nil
                    continue
                }
                guard let c = cols else { continue }
                let cells = expand(r.cells)
                if r.attrs.contains("group-head") || r.cells.contains(where: {
                    $0.scope == "rowgroup" && $0.text.range(of: "^(starters?|reserves?|bench)$",
                                                             options: [.regularExpression, .caseInsensitive]) != nil
                }) {
                    let t = r.cells[0].text.lowercased()
                    if t.hasPrefix("starter") { starter = true } else if t.hasPrefix("reserve") || t.hasPrefix("bench") { starter = false }
                    continue
                }
                guard cells.count >= c.count else { continue }
                let values: [(String, String)] = c.indices
                    .filter { i in i != nameIndex && i != numberIndex && !c[i].isEmpty && c[i] != c[nameIndex] }
                    .map { i in (c[i], cells[i].text) }
                let firstText = (nameIndex < cells.count ? cells[nameIndex] : cells[0]).text
                if r.attrs.contains("totals")
                    || firstText.range(of: "^(team )?totals?$", options: [.regularExpression, .caseInsensitive]) != nil
                    || cells[0].text.range(of: "^totals?$", options: [.regularExpression, .caseInsensitive]) != nil {
                    if totals == nil { totals = Dictionary(values, uniquingKeysWith: { a, _ in a }) }
                    continue
                }
                let cell = cells[nameIndex]
                let name = playerName(cell.html)
                var number = spanText(cell.html, "uniform")
                if number.isEmpty { number = numberIndex >= 0 ? cells[numberIndex].text : spanText(cell.html, "position") }
                guard !name.isEmpty, !["team", "tm"].contains(name.lowercased()), number.uppercased() != "TM" else { continue }
                let isStarter = starter ?? (cell.html.range(of: "(starter)", options: .caseInsensitive) != nil
                    || cell.html.contains("aria-hidden=\"true\">*</span>"))
                players.append(BoxScore.PlayerLine(number: number, name: BoxScore.displayName(name), starter: isStarter,
                                                   values: Dictionary(values, uniquingKeysWith: { a, _ in a })))
            }
            flush()
        }
        return out
    }

    /// Basketball keeps SIDEARM's column names (FG, 3PT, A, ORB-DRB).
    private static func group(_ title: String, labels: [String], players: [BoxScore.PlayerLine],
                              totals: [String: String]) -> BoxScore.PlayerGroup {
        guard labels.contains("FGM-A") else {
            return BoxScore.PlayerGroup(title: title, labels: labels, players: players, totals: totals)
        }
        func renamed(_ values: [String: String]) -> [(String, String)] {
            BoxScore.sidearmColumns(labels.map { ($0, values[$0] ?? "") })
        }
        func dict(_ pairs: [(String, String)]) -> [String: String] { Dictionary(pairs, uniquingKeysWith: { a, _ in a }) }
        return BoxScore.PlayerGroup(
            title: title,
            labels: renamed([:]).map(\.0),
            players: players.map { p in
                var q = p
                q.values = dict(renamed(p.values))
                return q
            },
            totals: totals.isEmpty ? totals : dict(renamed(totals))
        )
    }

    private static let skipped: Set<String> = ["MIN", "GS", "##"]

    /// The team's Team-tab totals come from a basketball box (as on SIDEARM).
    private static func team(_ name: String, groups: [BoxScore.PlayerGroup]) -> BoxScore.TeamTotals {
        let box = groups.first { $0.labels.contains("FG") }
        let totals = box?.totals ?? [:]
        let labels = (box?.labels ?? []).filter { !skipped.contains($0.uppercased()) && !(totals[$0] ?? "").isEmpty }
        var top: String?
        let points = { (p: BoxScore.PlayerLine) in Int(p.values["PTS"] ?? "") ?? -1 }
        if let best = box?.players.max(by: { points($0) < points($1) }), points(best) > 0 {
            top = "\(best.name) — \(points(best)) PTS"
            if let reb = best.values["REB"], !reb.isEmpty { top! += ", \(reb) REB" }
        }
        return BoxScore.TeamTotals(
            name: name,
            labels: labels,
            values: Dictionary(uniqueKeysWithValues: labels.map { ($0, totals[$0] ?? "") }),
            topScorer: top,
            players: box?.players ?? [],
            playerLabels: box?.labels ?? [],
            groups: groups
        )
    }

    // MARK: team comparisons

    /// "FIRST DOWNS" → "First Downs", "PUNTS: Number-Yards" → "Punts: Number-Yards".
    private static func titleCase(_ s: String) -> String {
        let small: Set<String> = ["of", "in", "the", "and", "per"]
        return s.components(separatedBy: " ").enumerated().map { i, w in
            if w.filter(\.isLetter).count < 2 || w.contains(where: \.isLowercase) { return w }
            let lw = w.lowercased()
            return i > 0 && small.contains(lw) ? lw : lw.prefix(1).uppercased() + lw.dropFirst()
        }.joined(separator: " ")
    }

    private static func comparison(_ tables: [String], names: [String]) -> [StatLine] {
        var out: [StatLine] = []
        for table in tables {
            let rs = rows(table)
            guard let headIndex = rs.firstIndex(where: { $0.cells.count >= 3 && $0.cells.allSatisfy(\.header) }) else { continue }
            let labels = rs[headIndex].cells.map(\.text)
            let body = rs.indices.filter { $0 != headIndex }.map { rs[$0] }
            if labels.count == 3 {
                let teamCols = (0..<3).filter { teamIndex(labels[$0], names, exact: true) != nil }
                if teamCols.count == 2, let labelCol = (0..<3).first(where: { !teamCols.contains($0) }),
                   let awayCol = teamCols.first(where: { teamIndex(labels[$0], names, exact: true) == 0 }),
                   let homeCol = teamCols.first(where: { $0 != awayCol }) {
                    let three = body.filter { $0.cells.count == 3 }
                    let marked = three.contains { $0.cells[labelCol].attrs.contains("totals") }
                    for r in three {
                        if marked && !r.cells[labelCol].attrs.contains("totals") { continue }
                        let label = titleCase(firstLine(r.cells[labelCol].html))
                        guard !label.isEmpty else { continue }
                        out.append(StatLine(label: label, away: firstLine(r.cells[awayCol].html),
                                            home: firstLine(r.cells[homeCol].html)))
                    }
                    continue
                }
            }
            if labels.last?.lowercased() == "total", !labels[0].isEmpty {
                let same = body.filter { $0.cells.count == labels.count }
                if let away = same.first(where: { teamIndex($0.cells[0].text, names, exact: true) == 0 }),
                   let home = same.first(where: { teamIndex($0.cells[0].text, names, exact: true) == 1 }),
                   let a = away.cells.last?.text, let h = home.cells.last?.text {
                    out.append(StatLine(label: titleCase(labels[0]), away: a, home: h))
                }
            }
        }
        var seen = Set<String>()
        return out.filter { seen.insert($0.label).inserted }
    }

    /// No team table on the page: the first player table's totals (batting).
    private static func groupTotals(_ groups: [[BoxScore.PlayerGroup]]) -> [StatLine] {
        guard let away = groups[0].first(where: { !$0.totals.isEmpty }),
              let home = groups[1].first(where: { $0.title == away.title && !$0.totals.isEmpty })
        else { return [] }
        return away.labels.compactMap { label in
            let a = away.totals[label] ?? "", h = home.totals[label] ?? ""
            return a.isEmpty && h.isEmpty ? nil : StatLine(label: BoxScore.prettyLabel(label), away: a, home: h)
        }
    }

    // MARK: regex helpers

    private static var cache: [String: NSRegularExpression] = [:]
    private static let lock = NSLock()

    private static func regex(_ pattern: String) -> NSRegularExpression {
        lock.lock()
        defer { lock.unlock() }
        if let r = cache[pattern] { return r }
        // Patterns are compile-time constants; dotall for multi-line HTML.
        let r = try! NSRegularExpression(pattern: pattern, options: [.dotMatchesLineSeparators, .caseInsensitive])
        cache[pattern] = r
        return r
    }

    /// Capture groups of the first match.
    private static func match(_ text: String, _ pattern: String) -> [String]? {
        let ns = text as NSString
        guard let m = regex(pattern).firstMatch(in: text, range: NSRange(location: 0, length: ns.length)) else { return nil }
        return (1..<max(m.numberOfRanges, 2)).map { i in
            i < m.numberOfRanges && m.range(at: i).location != NSNotFound ? ns.substring(with: m.range(at: i)) : ""
        }
    }

    /// Capture groups of every match.
    private static func all(_ text: String, _ pattern: String) -> [[String]] {
        let ns = text as NSString
        return regex(pattern).matches(in: text, range: NSRange(location: 0, length: ns.length)).map { m in
            (1..<m.numberOfRanges).map { i in
                m.range(at: i).location == NSNotFound ? "" : ns.substring(with: m.range(at: i))
            }
        }
    }

    private static func stripTags(_ html: String) -> String {
        html.replacingOccurrences(of: "<[^>]+>", with: " ", options: .regularExpression)
            .replacingOccurrences(of: "&amp;", with: "&")
            .replacingOccurrences(of: "&#39;", with: "'")
            .replacingOccurrences(of: "&nbsp;", with: " ")
            .replacingOccurrences(of: "\\s+", with: " ", options: .regularExpression)
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
