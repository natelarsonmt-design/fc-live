import Foundation

// MARK: - Box score (parsed from fcsports.org boxscore.aspx pages)
//
// Every finished game's feed row links a boxscore.aspx page. Each team has a
// stats table captioned "<Team> - Team Statistics" whose <tfoot> Totals row
// carries data-label attributes (FG, 3PT, REB, PTS, …) — the same generic
// shape across sports, which is what BoxscoreParser reads.

struct BoxScore: Hashable {
    struct TeamTotals: Hashable {
        var name: String
        var labels: [String]              // encounter order
        var values: [String: String]      // data-label → value
        var topScorer: String?            // "Liz Lukken — 23 PTS, 3 REB"
        /// Each player's line, page order (starters first).
        var players: [PlayerLine] = []
        /// The players' columns, page order (MIN, FG, 3PT, …, PTS).
        var playerLabels: [String] = []

        /// Players-tab columns: basketball's key numbers first.
        var playerColumns: [String] {
            guard playerLabels.contains("FG") else { return playerLabels }
            let order = ["MIN", "PTS", "REB", "A", "FG", "3PT", "FT", "ORB-DRB", "STL", "BLK", "TO", "PF"]
            func rank(_ label: String) -> Int { order.firstIndex(of: label) ?? order.count }
            return playerLabels.enumerated()
                .sorted { (rank($0.element), $0.offset) < (rank($1.element), $1.offset) }
                .map(\.element)
        }
    }

    struct PlayerLine: Hashable, Identifiable {
        var number: String
        var name: String
        var starter: Bool
        var values: [String: String]
        var id: String { number + name }
    }

    /// Column heading on the Players tab.
    static func shortLabel(_ raw: String) -> String {
        switch raw.uppercased() {
        case "A": return "AST"
        case "ORB-DRB": return "O-D"
        default: return raw
        }
    }

    struct LineRow: Hashable {
        var name: String
        var periods: [String]
        var total: String
    }

    var periodHeaders: [String]           // ["1","2","3","4"] / halves / quarters
    var lineRows: [LineRow]
    var teams: [TeamTotals]               // page order (visitor first on fcsports.org)

    func team(matching name: String) -> TeamTotals? {
        let n = name.lowercased().trimmingCharacters(in: .whitespaces)
        return teams.first {
            let t = $0.name.lowercased()
            return t == n || t.contains(n) || n.contains(t)
        }
    }

    /// Away-vs-home comparison rows for the game detail screen.
    func statLines(awayName: String, homeName: String) -> [StatLine] {
        guard let away = team(matching: awayName), let home = team(matching: homeName) else {
            return []
        }
        return away.labels.compactMap { label in
            guard let a = away.values[label], let h = home.values[label] else { return nil }
            return StatLine(label: Self.prettyLabel(label), away: a, home: h)
        }
    }

    static func prettyLabel(_ raw: String) -> String {
        switch raw.uppercased() {
        case "FG", "FGM-FGA": return "Field Goals"
        case "3PT", "3FGM-3FGA": return "3-Pointers"
        case "FT", "FTM-FTA": return "Free Throws"
        case "REB": return "Rebounds"
        case "ORB-DRB": return "Off-Def Rebounds"
        case "A": return "Assists"
        case "TO": return "Turnovers"
        case "STL": return "Steals"
        case "BLK": return "Blocks"
        case "PF": return "Fouls"
        case "PTS": return "Points"
        case "K": return "Kills"
        case "E": return "Errors"
        case "TA": return "Attempts"
        case "SA": return "Service Aces"
        case "DIG": return "Digs"
        case "BS": return "Block Solos"
        case "BA": return "Block Assists"
        default: return raw
        }
    }
}

enum BoxscoreParser {

    /// Labels that are per-player bookkeeping, not team-comparison stats.
    private static let skippedLabels: Set<String> = ["MIN", "GS", "##"]

    static func parse(html: String) -> BoxScore? {
        let teams = parseTeams(from: html)
        let (headers, rows) = parseLineScore(from: html)
        guard !teams.isEmpty || !rows.isEmpty else { return nil }
        return BoxScore(periodHeaders: headers, lineRows: rows, teams: teams)
    }

    // MARK: team totals

    private static func parseTeams(from html: String) -> [BoxScore.TeamTotals] {
        let captionRE = regex("<caption[^>]*>\\s*([^<]*?)\\s*-\\s*Team Statistics\\s*</caption>")
        let nsHTML = html as NSString
        let captions = captionRE.matches(in: html, range: NSRange(location: 0, length: nsHTML.length))
        guard !captions.isEmpty else { return [] }

        var teams: [BoxScore.TeamTotals] = []
        for (index, match) in captions.enumerated() {
            let name = nsHTML.substring(with: match.range(at: 1))
                .replacingOccurrences(of: "&amp;", with: "&")
                .trimmingCharacters(in: .whitespacesAndNewlines)
            let sectionStart = match.range.location
            let sectionEnd = index + 1 < captions.count ? captions[index + 1].range.location : nsHTML.length
            let section = nsHTML.substring(with: NSRange(location: sectionStart, length: sectionEnd - sectionStart))

            guard let totals = totalsRow(in: section) else { continue }
            var labels: [String] = []
            var values: [String: String] = [:]
            for (label, value) in totals where !skippedLabels.contains(label.uppercased()) {
                if values[label] == nil { labels.append(label) }
                values[label] = value
            }
            guard !labels.isEmpty else { continue }

            let (playerLabels, players) = players(in: section)
            teams.append(BoxScore.TeamTotals(
                name: name,
                labels: labels,
                values: values,
                topScorer: topScorer(in: section),
                players: players,
                playerLabels: playerLabels
            ))
        }
        return teams
    }

    /// data-label cells of the first <tfoot> row (the "Totals" line).
    private static func totalsRow(in section: String) -> [(String, String)]? {
        guard let tfoot = firstGroup(in: section, pattern: "<tfoot>(.*?)</tfoot>"),
              let firstRow = firstGroup(in: tfoot, pattern: "<tr[^>]*>(.*?)</tr>")
        else { return nil }
        let cells = groups(in: firstRow, pattern: "data-label=\"([^\"]+)\"[^>]*>(.*?)</td>")
        let pairs = cells.map { (stripTags($0[0]), stripTags($0[1])) }.filter { !$0.1.isEmpty }
        return pairs.isEmpty ? nil : pairs
    }

    /// Player rows of a team's table: only tables with a "Player" column
    /// (football's team table lists stat categories as rows instead).
    private static func players(in section: String) -> ([String], [BoxScore.PlayerLine]) {
        guard let thead = firstGroup(in: section, pattern: "<thead>(.*?)</thead>"),
              firstGroup(in: thead, pattern: ">\\s*(Player)\\s*</th>") != nil,
              let tbody = firstGroup(in: section, pattern: "<tbody>(.*?)(</tbody>|<tfoot>)")
        else { return ([], []) }
        var labels: [String] = []
        var players: [BoxScore.PlayerLine] = []
        for row in tbody.components(separatedBy: "<tr") {
            guard let rawName = firstGroup(in: row, pattern: "scope=\"row\"[^>]*>(.*?)</th>") else { continue }
            let number = firstGroup(in: rawName, pattern: "<span[^>]*>(.*?)</span>").map(stripTags) ?? ""
            let name = stripTags(rawName.replacingOccurrences(
                of: "<span[^>]*>.*?</span>", with: "", options: .regularExpression))
            guard !name.isEmpty, name.lowercased() != "team", name.lowercased() != "totals" else { continue }
            var values: [String: String] = [:]
            for cell in groups(in: row, pattern: "data-label=\"([^\"]+)\"[^>]*>(.*?)</td>") {
                let label = stripTags(cell[0])
                guard label.uppercased() != "GS", label != "##" else { continue }
                values[label] = stripTags(cell[1])
                if !labels.contains(label) { labels.append(label) }
            }
            guard !values.isEmpty else { continue }
            let starter = firstGroup(in: row, pattern: "<td[^>]*>\\s*(\\*)\\s*</td>") != nil
            players.append(BoxScore.PlayerLine(number: number, name: name, starter: starter, values: values))
        }
        return (labels, players)
    }

    private static func topScorer(in section: String) -> String? {
        guard let tbody = firstGroup(in: section, pattern: "<tbody>(.*?)(</tbody>|<tfoot>)") else { return nil }
        var best: (name: String, pts: Int, reb: String?)?
        for row in tbody.components(separatedBy: "<tr") {
            guard let rawName = firstGroup(in: row, pattern: "scope=\"row\"[^>]*>(.*?)</th>") else { continue }
            let name = stripTags(rawName.replacingOccurrences(
                of: "<span[^>]*>.*?</span>", with: "", options: .regularExpression))
            guard !name.isEmpty, name.lowercased() != "team", name.lowercased() != "totals" else { continue }
            guard let ptsText = firstGroup(in: row, pattern: "data-label=\"PTS\"[^>]*>(.*?)</td>"),
                  let pts = Int(stripTags(ptsText)) else { continue }
            if best == nil || pts > best!.pts {
                let reb = firstGroup(in: row, pattern: "data-label=\"REB\"[^>]*>(.*?)</td>").map(stripTags)
                best = (name, pts, reb)
            }
        }
        guard let b = best, b.pts > 0 else { return nil }
        var line = "\(b.name) — \(b.pts) PTS"
        if let reb = b.reb, !reb.isEmpty { line += ", \(reb) REB" }
        return line
    }

    // MARK: line score

    private static func parseLineScore(from html: String) -> ([String], [BoxScore.LineRow]) {
        guard let table = firstGroup(
            in: html,
            pattern: "<caption[^>]*>\\s*Team Score[^<]*</caption>(.*?)</table>")
        else { return ([], []) }

        var headers: [String] = []
        if let thead = firstGroup(in: table, pattern: "<thead>(.*?)</thead>") {
            for cell in groups(in: thead, pattern: "<th[^>]*>(.*?)</th>") {
                let text = stripTags(cell[0])
                // period columns are short: "1", "2", "OT", "OT2"…
                if text.count <= 3, text.rangeOfCharacter(from: .decimalDigits) != nil || text.hasPrefix("OT") {
                    headers.append(text)
                }
            }
        }

        var rows: [BoxScore.LineRow] = []
        if let tbody = firstGroup(in: table, pattern: "<tbody>(.*?)</tbody>") {
            for chunk in tbody.components(separatedBy: "<tr") {
                guard let name = firstGroup(in: chunk, pattern: "scope=\"row\"[^>]*>(.*?)</th>").map(stripTags),
                      !name.isEmpty else { continue }
                var periods: [String] = []
                var total = ""
                for cell in groups(in: chunk, pattern: "<td class=\"([^\"]*)\"[^>]*>(.*?)</td>") {
                    let classes = cell[0]
                    let text = stripTags(cell[1])
                    guard classes.contains("text-right") else { continue }
                    if classes.contains("text-bold") {
                        total = text
                    } else if !classes.contains("hide-on-small-down") {
                        periods.append(text)
                    }
                }
                guard !total.isEmpty || !periods.isEmpty else { continue }
                rows.append(BoxScore.LineRow(name: name, periods: periods, total: total))
            }
        }
        return (headers, rows)
    }

    // MARK: regex helpers

    private static func regex(_ pattern: String) -> NSRegularExpression {
        // Patterns are compile-time constants; dotall for multi-line HTML.
        try! NSRegularExpression(pattern: pattern, options: [.dotMatchesLineSeparators, .caseInsensitive])
    }

    private static func firstGroup(in text: String, pattern: String) -> String? {
        let ns = text as NSString
        guard let m = regex(pattern).firstMatch(in: text, range: NSRange(location: 0, length: ns.length)),
              m.numberOfRanges > 1 else { return nil }
        return ns.substring(with: m.range(at: 1))
    }

    /// All matches; each element holds the capture groups of one match.
    private static func groups(in text: String, pattern: String) -> [[String]] {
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

// MARK: - Fetching

extension FCSportsAPI {
    /// Downloads and parses the box score linked from a finished game's feed row.
    static func fetchBoxScore(from url: URL) async throws -> BoxScore? {
        var request = URLRequest(url: url)
        request.timeoutInterval = 12
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse, http.statusCode == 200 else {
            throw URLError(.badServerResponse)
        }
        return BoxscoreParser.parse(html: String(decoding: data, as: UTF8.self))
    }
}
