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
        /// Every player table, page order (Passing, Rushing, …; Batting,
        /// Pitching; Players and Goalkeeping). Empty: one group from players.
        var groups: [PlayerGroup] = []

        /// Players-tab columns: basketball's key numbers first.
        var playerColumns: [String] { BoxScore.columnOrder(playerLabels) }

        /// The Players tab's tables for this team.
        var playerGroups: [PlayerGroup] {
            if !groups.isEmpty { return groups }
            return players.isEmpty ? [] : [PlayerGroup(title: "Players", labels: playerLabels, players: players, totals: values)]
        }
    }

    /// One player table: a title, its columns and each player's line.
    struct PlayerGroup: Hashable, Identifiable {
        var title: String
        var labels: [String]
        var players: [PlayerLine]
        var totals: [String: String] = [:]
        var id: String { title }
        var columns: [String] { BoxScore.columnOrder(labels) }
    }

    /// Basketball's key numbers first; other sports keep the page order.
    static func columnOrder(_ labels: [String]) -> [String] {
        guard labels.contains("FG") else { return labels }
        let order = ["MIN", "PTS", "REB", "A", "FG", "3PT", "FT", "ORB-DRB", "STL", "BLK", "TO", "PF"]
        func rank(_ label: String) -> Int { order.firstIndex(of: label) ?? order.count }
        return labels.enumerated()
            .sorted { (rank($0.element), $0.offset) < (rank($1.element), $1.offset) }
            .map(\.element)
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
    /// Away-vs-home rows printed on the page, visitor first (PrestoSports
    /// "Team Statistics" tables); used when the teams have no totals row.
    var comparison: [StatLine] = []

    func team(matching name: String) -> TeamTotals? {
        let n = name.lowercased().trimmingCharacters(in: .whitespaces)
        return teams.first {
            let t = $0.name.lowercased()
            return t == n || t.contains(n) || n.contains(t)
        }
    }

    /// Away and home sections: by name when the page uses the schedule's names,
    /// else page order (SIDEARM and PrestoSports both print the visitor first).
    func pair(awayName: String, homeName: String) -> (away: TeamTotals, home: TeamTotals)? {
        let a = team(matching: awayName)
        let h = team(matching: homeName)
        guard teams.count == 2 else {
            if let a = a, let h = h, a != h { return (a, h) }
            return nil
        }
        let swapped = (a == teams[1] && h != teams[1]) || (h == teams[0] && a != teams[0])
        return swapped ? (teams[1], teams[0]) : (teams[0], teams[1])
    }

    /// PrestoSports and live-stats column names → the SIDEARM box score's,
    /// so every game's tabs read the same.
    private static let sidearmNames: [String: String] = [
        "FGM-A": "FG", "3PM-A": "3PT", "FTM-A": "FT", "AST": "A",
        "MINUTES": "MIN", "POINTS": "PTS", "FGAM": "FG", "TPAM": "3PT", "FTMA": "FT",
        "TOTALREBOUNDS": "REB", "ASSISTS": "A", "STEALS": "STL", "BLOCKS": "BLK",
        "TURNOVERS": "TO", "PERSONALFOULS": "PF",
    ]
    private static let offensive: Set<String> = ["OREB", "OFFENSIVEREBOUNDS"]
    private static let defensive: Set<String> = ["DREB", "DEFENSIVEREBOUNDS"]

    /// Renames columns to SIDEARM's and folds offensive + defensive rebounds
    /// into one "ORB-DRB" column, keeping the page order.
    static func sidearmColumns(_ pairs: [(String, String)]) -> [(String, String)] {
        let off = pairs.first { offensive.contains($0.0.uppercased()) }?.1
        let def = pairs.first { defensive.contains($0.0.uppercased()) }?.1
        return pairs.compactMap { label, value in
            let key = label.uppercased()
            if offensive.contains(key) {
                guard let def else { return (label, value) }
                let o = off ?? ""
                return ("ORB-DRB", o.isEmpty && def.isEmpty ? "" : "\(o)-\(def)")
            }
            if defensive.contains(key) { return off == nil ? (label, value) : nil }
            return (sidearmNames[key] ?? label, value)
        }
    }

    /// "M. JOURDAN" → "M. Jourdan"; mixed-case names stay as they are.
    static func displayName(_ raw: String) -> String {
        let name = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.contains(where: \.isLowercase) else { return name }
        func capitalized(_ part: Substring) -> String {
            var word = part.prefix(1).uppercased() + part.dropFirst()
            for prefix in ["Mc", "O'"] where word.hasPrefix(prefix) && word.count > prefix.count {
                let rest = word.dropFirst(prefix.count)
                word = prefix + rest.prefix(1).uppercased() + rest.dropFirst()
            }
            return word
        }
        return name.lowercased().split(separator: " ").map { word in
            word.split(separator: "-", omittingEmptySubsequences: false).map(capitalized).joined(separator: "-")
        }.joined(separator: " ")
    }

    /// Away-vs-home comparison rows for the game detail screen.
    func statLines(awayName: String, homeName: String) -> [StatLine] {
        guard let sides = pair(awayName: awayName, homeName: homeName) else { return comparison }
        let (away, home) = sides
        let totals: [StatLine] = away.labels.compactMap { label in
            guard let a = away.values[label], let h = home.values[label] else { return nil }
            return StatLine(label: Self.prettyLabel(label), away: a, home: h)
        }
        if !totals.isEmpty { return totals }
        let swapped = teams.count == 2 && away == teams[1] && away != teams[0]
        return swapped ? comparison.map { StatLine(label: $0.label, away: $0.home, home: $0.away) } : comparison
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
        case "AB": return "At Bats"
        case "R": return "Runs"
        case "H": return "Hits"
        case "BB": return "Walks"
        case "SO": return "Strikeouts"
        case "LOB": return "Left on Base"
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

    /// A SIDEARM boxscore.aspx page or a PrestoSports /boxscores/*.xml page.
    static func parse(html: String) -> BoxScore? {
        let teams = parseTeams(from: html)
        let (headers, rows) = parseLineScore(from: html)
        guard !teams.isEmpty || !rows.isEmpty else { return parsePresto(html: html) }
        return BoxScore(periodHeaders: headers, lineRows: rows, teams: categoryGroups(html, teams))
    }

    // MARK: SIDEARM category tables

    private static let notCategories = ["team statistics", "box score", "play by play", "scoring", "summary", "score by"]

    /// Tables captioned "<Team> - <Category>" (Passing, Rushing, Batting,
    /// Pitching, …) become extra player groups for that team.
    private static func categoryGroups(_ html: String, _ teams: [BoxScore.TeamTotals]) -> [BoxScore.TeamTotals] {
        var order: [String] = []
        var extra: [String: [BoxScore.PlayerGroup]] = [:]
        for m in groups(in: html, pattern: "<caption[^>]*>\\s*([^<]+?)\\s+-\\s+([^<]+?)\\s*</caption>(.*?)</table>") {
            let team = stripTags(m[0]), title = stripTags(m[1])
            if team.lowercased().hasPrefix("play by play") || notCategories.contains(where: { title.lowercased().contains($0) }) {
                continue
            }
            guard let group = categoryGroup(title, m[2]) else { continue }
            if extra[team] == nil { order.append(team) }
            if !(extra[team] ?? []).contains(where: { $0.title == group.title }) { extra[team, default: []].append(group) }
        }
        guard !extra.isEmpty else { return teams }
        var out = teams.map { t -> BoxScore.TeamTotals in
            guard let more = extra.removeValue(forKey: t.name) else { return t }
            var u = t
            u.groups = t.playerGroups + more
            return u
        }
        for name in order {
            if let groups = extra[name] {
                out.append(BoxScore.TeamTotals(name: name, labels: [], values: [:], topScorer: nil, groups: groups))
            }
        }
        return out
    }

    private static func categoryGroup(_ title: String, _ table: String) -> BoxScore.PlayerGroup? {
        guard let thead = firstGroup(in: table, pattern: "<thead>(.*?)</thead>") else { return nil }
        let heads = groups(in: thead, pattern: "<th[^>]*>(.*?)</th>").map { stripTags($0[0]) }
        guard heads.count >= 2 else { return nil }
        let columns = Array(heads.dropFirst())
        var players: [BoxScore.PlayerLine] = []
        var labels: [String] = []
        let body = firstGroup(in: table, pattern: "<tbody>(.*?)</tbody>") ?? table
        for row in body.components(separatedBy: "<tr").dropFirst() {
            guard let rawName = firstGroup(in: row, pattern: "<th[^>]*>(.*?)</th>")
                    ?? firstGroup(in: row, pattern: "<td[^>]*>(.*?)</td>") else { continue }
            let number = (firstGroup(in: rawName, pattern: "<span[^>]*>(.*?)</span>").map(stripTags) ?? "")
                .trimmingCharacters(in: CharacterSet(charactersIn: "- "))
            let name = stripTags(rawName.replacingOccurrences(of: "<span[^>]*>.*?</span>", with: "", options: .regularExpression))
            guard !name.isEmpty, !["team", "totals", "total"].contains(name.lowercased()) else { continue }
            let cells = groups(in: row, pattern: "<td([^>]*)>(.*?)</td>")
            var values: [(String, String)] = cells.compactMap { c in
                firstGroup(in: c[0], pattern: "data-label=\"([^\"]+)\"").map { (stripTags($0), stripTags(c[1])) }
            }
            if values.isEmpty {
                // No data-label: the cells after the name line up with the headings.
                let tds = row.contains("<th") ? cells : Array(cells.dropFirst())
                values = Array(zip(columns, tds.map { stripTags($0[1]) }))
            }
            guard !values.isEmpty else { continue }
            for (l, _) in values where !labels.contains(l) { labels.append(l) }
            players.append(BoxScore.PlayerLine(number: number, name: BoxScore.displayName(name), starter: false,
                                               values: Dictionary(values, uniquingKeysWith: { a, _ in a })))
        }
        guard !players.isEmpty else { return nil }
        var totals: [String: String] = [:]
        if let foot = firstGroup(in: table, pattern: "<tfoot>(.*?)</tfoot>") {
            for c in groups(in: foot, pattern: "data-label=\"([^\"]+)\"[^>]*>(.*?)</td>") { totals[stripTags(c[0])] = stripTags(c[1]) }
        }
        return BoxScore.PlayerGroup(title: title, labels: labels, players: players, totals: totals)
    }

    /// PrestoSports pages: see PrestoBoxscoreParser.
    static func parsePresto(html: String) -> BoxScore? { PrestoBoxscoreParser.parse(html: html) }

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
    /// The app names itself when reading box score pages (as the relay does).
    static let boxScoreUserAgent = "HomestandLive/1.0 (+https://homestandlive.com; support@homestandlive.com)"

    /// A box score page the app can read: SIDEARM boxscore.aspx (conference or
    /// school site) or a PrestoSports /boxscores/ page. naiastats.prestosports.com
    /// answers apps with a browser challenge, so its links are left to the
    /// Full stats button.
    static func boxScoreURL(for game: Game) -> URL? {
        [game.statsURL, game.liveStatsURL].compactMap { $0 }.first { url in
            guard let host = url.host?.lowercased() else { return false }
            return url.absoluteString.range(of: "boxscore", options: .caseInsensitive) != nil
                && host != "naiastats.prestosports.com"
        }
    }

    /// boxScoreURL, or a PrestoSports conference "/links/…" game link that
    /// redirects to a box score page (others lead to video or tickets).
    static func resolveBoxScoreURL(for game: Game) async -> URL? {
        if let url = boxScoreURL(for: game) { return url }
        guard let link = [game.statsURL, game.liveStatsURL].compactMap({ $0 }).first(where: isPrestoGameLink)
        else { return nil }
        var request = URLRequest(url: link)
        request.httpMethod = "HEAD"
        request.timeoutInterval = 8
        request.setValue(boxScoreUserAgent, forHTTPHeaderField: "User-Agent")
        guard let result = try? await URLSession.shared.data(for: request, delegate: NoRedirects.shared),
              let http = result.1 as? HTTPURLResponse, (300..<400).contains(http.statusCode),
              let location = http.value(forHTTPHeaderField: "Location"),
              let target = URL(string: location, relativeTo: link)?.absoluteURL,
              target.path.contains("/boxscores/"),
              target.host?.lowercased() != "naiastats.prestosports.com"
        else { return nil }
        return target
    }

    static func isPrestoGameLink(_ url: URL) -> Bool {
        guard let host = url.host?.lowercased(), url.path.hasPrefix("/links/") else { return false }
        return Conferences.all.contains { $0.platform == .presto && host.hasSuffix($0.host) }
    }

    /// Reads a redirect's Location instead of following it.
    private final class NoRedirects: NSObject, URLSessionTaskDelegate {
        static let shared = NoRedirects()
        func urlSession(_ session: URLSession, task: URLSessionTask,
                        willPerformHTTPRedirection response: HTTPURLResponse,
                        newRequest request: URLRequest) async -> URLRequest? { nil }
    }

    /// Downloads and parses a game's box score page.
    static func fetchBoxScore(from url: URL) async throws -> BoxScore? {
        var request = URLRequest(url: url)
        request.timeoutInterval = 12
        request.setValue(boxScoreUserAgent, forHTTPHeaderField: "User-Agent")
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse, http.statusCode == 200 else {
            throw URLError(.badServerResponse)
        }
        return BoxscoreParser.parse(html: String(decoding: data, as: UTF8.self))
    }
}
