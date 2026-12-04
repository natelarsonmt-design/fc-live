import Foundation

// MARK: - Live in-game stats (SIDEARM Stats)
//
// Schools on SIDEARM link "Live Stats" pages like
//   https://gobattlinbears.com/sidearmstats/mbball/summary
// Those pages are an Angular app that reads one JSON document per school +
// sport — the school's current (or most recent) game:
//   https://sidearmstats.com/<folder>/<sport>/game.json?detail=full
// <folder> comes from `window.livestats_foldername` on the school's page.
// The JSON carries score, clock, period, line score, team totals, leaders and
// the last few plays, refreshed by the stat crew in real time.
//
// PrestoSports-run schools (naiastats.prestosports.com) refuse automated
// requests, so they aren't covered here.

struct SidearmGameFile: Decodable {
    var game: SidearmGame
    var leaders: [String: LenientDictionary<[SidearmLeader]>]?   // "HomeTeam" → "Points" → [...]
    var stats: LenientDictionary<SidearmTeamStats>?              // "HomeTeam" / "VisitingTeam"

    enum CodingKeys: String, CodingKey {
        case game = "Game", leaders = "Leaders", stats = "Stats"
    }

    // Only the Game block is required; a malformed optional section is dropped
    // rather than failing the whole document.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        game = try c.decode(SidearmGame.self, forKey: .game)
        let rawLeaders = try? c.decodeIfPresent(
            LenientDictionary<LenientDictionary<[SidearmLeader]>>.self, forKey: .leaders)
        leaders = rawLeaders?.values
        let rawStats = try? c.decodeIfPresent(LenientDictionary<SidearmTeamStats>.self, forKey: .stats)
        stats = rawStats
    }
}

/// A JSON object whose entries are decoded one by one; bad entries are skipped.
struct LenientDictionary<Value: Decodable>: Decodable {
    var values: [String: Value] = [:]

    subscript(key: String) -> Value? { values[key] }

    private struct Key: CodingKey {
        var stringValue: String
        var intValue: Int? { nil }
        init?(stringValue: String) { self.stringValue = stringValue }
        init?(intValue: Int) { nil }
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: Key.self)
        for key in c.allKeys {
            if let v = try? c.decode(Value.self, forKey: key) { values[key.stringValue] = v }
        }
    }
}

struct SidearmGame: Decodable {
    var type: String?
    var hasStarted: Bool?
    var isComplete: Bool?
    var date: String?                 // "11/29/2026"
    var periodsRegulation: Int?
    var period: Int?
    var clockSeconds: Int?
    var rules: Rules?
    var homeTeam: SidearmTeam
    var visitingTeam: SidearmTeam
    var lastPlays: [SidearmPlay]?

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        type = (try? c.decodeIfPresent(String.self, forKey: .type)) ?? nil
        hasStarted = (try? c.decodeIfPresent(Bool.self, forKey: .hasStarted)) ?? nil
        isComplete = (try? c.decodeIfPresent(Bool.self, forKey: .isComplete)) ?? nil
        date = (try? c.decodeIfPresent(String.self, forKey: .date)) ?? nil
        periodsRegulation = ((try? c.decodeIfPresent(LenientInt.self, forKey: .periodsRegulation)) ?? nil)?.value
        period = ((try? c.decodeIfPresent(LenientInt.self, forKey: .period)) ?? nil)?.value
        clockSeconds = ((try? c.decodeIfPresent(LenientInt.self, forKey: .clockSeconds)) ?? nil)?.value
        rules = (try? c.decodeIfPresent(Rules.self, forKey: .rules)) ?? nil
        homeTeam = try c.decode(SidearmTeam.self, forKey: .homeTeam)
        visitingTeam = try c.decode(SidearmTeam.self, forKey: .visitingTeam)
        let plays = (try? c.decodeIfPresent([LenientPlay].self, forKey: .lastPlays)) ?? nil
        lastPlays = plays?.compactMap(\.play)
    }

    struct Rules: Decodable {
        var periodName: String?       // "Half", "Quarter", "Set", "Inning"
        var clockDirection: String?   // "Down" / "None"

        enum CodingKeys: String, CodingKey {
            case periodName = "PeriodName", clockDirection = "ClockDirection"
        }
    }

    enum CodingKeys: String, CodingKey {
        case type = "Type", hasStarted = "HasStarted", isComplete = "IsComplete", date = "Date"
        case periodsRegulation = "PeriodsRegulation", period = "Period", clockSeconds = "ClockSeconds"
        case rules = "Rules", homeTeam = "HomeTeam", visitingTeam = "VisitingTeam", lastPlays = "LastPlays"
    }
}

struct SidearmTeam: Decodable {
    var name: String?
    var score: LenientInt?
    var periodScores: [LenientString]?

    enum CodingKeys: String, CodingKey {
        case name = "Name", score = "Score", periodScores = "PeriodScores"
    }
}

struct SidearmPlayer: Decodable {
    var firstName: String?
    var lastName: String?
    var uniformNumber: String?

    var displayName: String {
        [firstName, lastName].compactMap { $0?.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }.joined(separator: " ")
    }

    enum CodingKeys: String, CodingKey {
        case firstName = "FirstName", lastName = "LastName", uniformNumber = "UniformNumber"
    }
}

struct SidearmLeader: Decodable {
    var player: SidearmPlayer?
    var value: LenientString?

    enum CodingKeys: String, CodingKey { case player = "Player", value = "Value" }
}

struct SidearmPlay: Decodable {
    var team: String?                 // "HomeTeam" / "VisitingTeam"
    var narrative: String?
    var period: LenientInt?
    var clockSeconds: LenientInt?
    var score: [String: LenientInt]?

    enum CodingKeys: String, CodingKey {
        case team = "Team", narrative = "Narrative", period = "Period"
        case clockSeconds = "ClockSeconds", score = "Score"
    }
}

/// One play; a malformed play decodes as nil instead of failing the list.
struct LenientPlay: Decodable {
    var play: SidearmPlay?
    init(from decoder: Decoder) throws { play = try? SidearmPlay(from: decoder) }
}

struct SidearmTeamStats: Decodable {
    var totals: Totals?
    var playerGroups: LenientDictionary<PlayerGroup>?

    /// A box-score table of players: Key maps field → column label.
    struct PlayerGroup: Decodable {
        var title: String?
        var key: [String: LenientString]?
        var values: [[String: LenientString]]?
        enum CodingKeys: String, CodingKey { case title = "Title", key = "Key", values = "Values" }
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        totals = try? c.decodeIfPresent(Totals.self, forKey: .totals)
        playerGroups = try? c.decodeIfPresent(LenientDictionary<PlayerGroup>.self, forKey: .playerGroups)
    }

    struct Totals: Decodable {
        var fullKey: [String: LenientString]?
        var values: [String: LenientString]?
        enum CodingKeys: String, CodingKey { case fullKey = "FullKey", values = "Values" }
    }

    enum CodingKeys: String, CodingKey { case totals = "Totals", playerGroups = "PlayerGroups" }
}

/// Accepts a JSON string, number, bool or null.
struct LenientString: Decodable, Hashable {
    var value: String
    init(from decoder: Decoder) throws {
        let c = try decoder.singleValueContainer()
        if let s = try? c.decode(String.self) { value = s }
        else if let i = try? c.decode(Int.self) { value = String(i) }
        else if let d = try? c.decode(Double.self) { value = String(d) }
        else if let b = try? c.decode(Bool.self) { value = b ? "true" : "false" }
        else { value = "" }
    }
}

struct LenientInt: Decodable, Hashable {
    var value: Int?
    init(from decoder: Decoder) throws {
        let c = try decoder.singleValueContainer()
        if let i = try? c.decode(Int.self) { value = i }
        else if let s = try? c.decode(String.self) { value = Int(s.trimmingCharacters(in: .whitespaces)) }
        else { value = nil }
    }
}

// MARK: - App-facing live snapshot

struct LiveGameStats: Hashable {
    struct Side: Hashable {
        var name: String
        var score: Int?
        var periodScores: [String]
        var totals: [String: String]          // stat key → value
        var leaders: [Leader]
        /// Box-score lines from the feed's player group, SIDEARM column names.
        var players: [BoxScore.PlayerLine] = []
        var playerLabels: [String] = []
        /// Other sports' player tables (Passing, Rushing, …; Batting, Pitching).
        var groups: [BoxScore.PlayerGroup] = []
    }

    struct Leader: Hashable {
        var category: String                  // "Points"
        var player: String                    // "Royce Robinson"
        var number: String?                   // "50"
        var value: String                     // "18"
    }

    struct Play: Hashable {
        var isHome: Bool?
        var narrative: String
        var time: String                      // "2nd Half 0:07"
        var score: String?                    // "62-56" (away-home)
    }

    var hasStarted: Bool
    var isComplete: Bool
    var gameDate: String?                     // "11/29/2026"
    var periodName: String
    var period: Int
    var periodsRegulation: Int
    var clockSeconds: Int?
    var away: Side
    var home: Side
    var fullKeys: [String: String]            // stat key → long label
    var recentPlays: [Play]                   // newest first

    var isLive: Bool { hasStarted && !isComplete }

    /// "8:42 · 2nd Half", "Final", "Final/OT".
    var statusText: String {
        if isComplete {
            return period > periodsRegulation ? "Final/\(Self.overtimeLabel(period - periodsRegulation))" : "Final"
        }
        guard hasStarted else { return "Pregame" }
        let label = periodLabel(period)
        if let secs = clockSeconds, clockRuns {
            return "\(Self.clock(secs)) · \(label)"
        }
        return label
    }

    private var clockRuns: Bool { !["Inning", "Set", "Game"].contains(periodName) }

    func periodLabel(_ p: Int) -> String {
        if p > periodsRegulation, clockRuns { return Self.overtimeLabel(p - periodsRegulation) }
        switch periodName {
        case "Quarter": return "Q\(p)"
        case "Inning": return "\(Self.ordinal(p)) Inn"
        default: return "\(Self.ordinal(p)) \(periodName)"
        }
    }

    var periodHeaders: [String] {
        let count = max(away.periodScores.count, home.periodScores.count)
        return (0..<count).map { i in
            let p = i + 1
            return p > periodsRegulation && clockRuns ? Self.overtimeLabel(p - periodsRegulation) : String(p)
        }
    }

    static func overtimeLabel(_ n: Int) -> String { n <= 1 ? "OT" : "\(n)OT" }

    static func clock(_ seconds: Int) -> String {
        String(format: "%d:%02d", seconds / 60, seconds % 60)
    }

    static func ordinal(_ n: Int) -> String {
        let suffix: String
        switch (n % 100, n % 10) {
        case (11...13, _): suffix = "th"
        case (_, 1): suffix = "st"
        case (_, 2): suffix = "nd"
        case (_, 3): suffix = "rd"
        default: suffix = "th"
        }
        return "\(n)\(suffix)"
    }

    // MARK: Team-stat comparison rows

    /// Preferred stat keys per sport family, in display order.
    private static let preferredKeys: [(key: String, label: String)] = [
        // basketball
        ("Fgam", "Field Goals"), ("ShootingPercentage", "FG %"), ("Tpam", "3-Pointers"),
        ("Tppercentage", "3PT %"), ("Ftma", "Free Throws"), ("TotalRebounds", "Rebounds"),
        ("OffensiveRebounds", "Off. Rebounds"), ("Assists", "Assists"), ("Turnovers", "Turnovers"),
        ("Steals", "Steals"), ("Blocks", "Blocks"), ("PointsInPaint", "Points in Paint"),
        ("PointsOffTurnovers", "Points off TO"), ("PointsFromBench", "Bench Points"),
        ("LargestLead", "Largest Lead"),
        // football
        ("FirstDowns", "First Downs"), ("Plays", "Total Offense"), ("RushYards", "Rushing Yards"),
        ("RushAttempts", "Rush Attempts"), ("PassYards", "Passing Yards"), ("Passing", "Comp-Att-Int"),
        ("ThirdEff", "3rd Down"), ("FourthEff", "4th Down"), ("Penalties", "Penalties"),
        ("FumbLost", "Fumbles Lost"), ("Possession", "Possession"),
    ]

    /// Away-vs-home rows, curated for known sports; anything else falls back
    /// to every shared stat (labelled by the feed's long names).
    var statLines: [StatLine] {
        let shared = Set(away.totals.keys).intersection(home.totals.keys)
        var lines: [StatLine] = []
        for (key, label) in Self.preferredKeys where shared.contains(key) {
            let a = away.totals[key] ?? "", h = home.totals[key] ?? ""
            if a.isEmpty && h.isEmpty { continue }
            lines.append(StatLine(label: label, away: a, home: h))
        }
        if lines.isEmpty {
            for key in shared.sorted() {
                let a = away.totals[key] ?? "", h = home.totals[key] ?? ""
                if a.isEmpty && h.isEmpty { continue }
                lines.append(StatLine(label: fullKeys[key] ?? key, away: a, home: h))
                if lines.count == 14 { break }
            }
        }
        return lines
    }

    /// Line score in the shape the game screen already draws for box scores.
    func boxScore(awayName: String, homeName: String) -> BoxScore {
        func row(_ side: Side, name: String) -> BoxScore.LineRow {
            BoxScore.LineRow(name: name, periods: side.periodScores, total: side.score.map(String.init) ?? "–")
        }
        let teams = [(away, awayName), (home, homeName)]
            .filter { !$0.0.players.isEmpty || !$0.0.groups.isEmpty }
            .map { side, name in
                BoxScore.TeamTotals(name: name, labels: [], values: [:], topScorer: nil,
                                    players: side.players, playerLabels: side.playerLabels, groups: side.groups)
            }
        return BoxScore(periodHeaders: periodHeaders,
                        lineRows: [row(away, name: awayName), row(home, name: homeName)],
                        teams: teams)
    }
}

// MARK: - Mapping SIDEARM JSON → LiveGameStats

enum LiveStatsParser {

    static let leaderOrder = ["Points", "Rebounds", "Assists", "Passing", "Rushing", "Receiving",
                              "Kills", "Digs", "Hits", "RBI"]

    static func parse(data: Data) -> LiveGameStats? {
        guard let file = try? JSONDecoder().decode(SidearmGameFile.self, from: data) else { return nil }
        return map(file, order: feedOrder(String(decoding: data, as: UTF8.self)))
    }

    /// The feed's own order of player groups and of each group's columns
    /// (JSONDecoder drops key order): "<Group>":{"Title":"…","Key":{…}}.
    struct FeedOrder {
        var groups: [String] = []
        var fields: [String: [String]] = [:]
    }

    static func feedOrder(_ text: String) -> FeedOrder {
        var order = FeedOrder()
        let pattern = #""([A-Za-z0-9]+)"\s*:\s*\{\s*"Title"\s*:\s*"[^"]*"\s*,\s*"Key"\s*:\s*\{([^{}]*)\}"#
        guard let re = try? NSRegularExpression(pattern: pattern) else { return order }
        let ns = text as NSString
        for m in re.matches(in: text, range: NSRange(location: 0, length: ns.length)) where m.numberOfRanges == 3 {
            let id = ns.substring(with: m.range(at: 1))
            guard order.fields[id] == nil else { continue }
            let body = ns.substring(with: m.range(at: 2)) as NSString
            let keyRE = try? NSRegularExpression(pattern: #""([^"]+)"\s*:"#)
            order.groups.append(id)
            order.fields[id] = keyRE?.matches(in: body as String, range: NSRange(location: 0, length: body.length))
                .map { body.substring(with: $0.range(at: 1)) } ?? []
        }
        return order
    }

    static func map(_ file: SidearmGameFile, order: FeedOrder = FeedOrder()) -> LiveGameStats {
        let g = file.game
        func side(_ team: SidearmTeam, key: String) -> LiveGameStats.Side {
            let totals = file.stats?[key]?.totals?.values?.mapValues(\.value) ?? [:]
            var leaders: [LiveGameStats.Leader] = []
            if let byCategory = file.leaders?[key] {
                let ordered = leaderOrder.filter { byCategory[$0] != nil }
                    + byCategory.values.keys.filter { !leaderOrder.contains($0) }.sorted()
                for category in ordered {
                    guard let top = byCategory[category]?.first,
                          let player = top.player, !player.displayName.isEmpty,
                          let value = top.value?.value, !value.isEmpty, value != "0",
                          !leaders.contains(where: { $0.category == category })
                    else { continue }
                    leaders.append(.init(category: category, player: player.displayName,
                                         number: player.uniformNumber, value: value))
                }
            }
            let (playerLabels, players) = playerLines(file.stats?[key]?.playerGroups)
            return .init(name: cleanName(team.name ?? ""),
                         score: team.score?.value,
                         periodScores: (team.periodScores ?? []).map(\.value),
                         totals: totals,
                         leaders: leaders,
                         players: players,
                         playerLabels: playerLabels,
                         groups: playerGroups(file.stats?[key]?.playerGroups, order: order))
        }

        let fullKeys = file.stats?["HomeTeam"]?.totals?.fullKey?.mapValues(\.value) ?? [:]
        var stats = LiveGameStats(
            hasStarted: g.hasStarted ?? false,
            isComplete: g.isComplete ?? false,
            gameDate: g.date,
            periodName: g.rules?.periodName ?? "Period",
            period: max(g.period ?? 1, 1),
            periodsRegulation: max(g.periodsRegulation ?? 2, 1),
            clockSeconds: g.rules?.clockDirection == "None" ? nil : g.clockSeconds,
            away: side(g.visitingTeam, key: "VisitingTeam"),
            home: side(g.homeTeam, key: "HomeTeam"),
            fullKeys: fullKeys,
            recentPlays: []
        )
        let base = stats
        stats.recentPlays = (g.lastPlays ?? []).compactMap { play in
            guard let text = play.narrative?.trimmingCharacters(in: .whitespacesAndNewlines),
                  !text.isEmpty else { return nil }
            var time = play.period?.value.map { base.periodLabel($0) } ?? ""
            if let secs = play.clockSeconds?.value, base.clockSeconds != nil {
                time += " \(LiveGameStats.clock(secs))"
            }
            var score: String?
            if let a = play.score?["VisitingTeam"]?.value, let h = play.score?["HomeTeam"]?.value {
                score = "\(a)-\(h)"
            }
            return .init(isHome: play.team.map { $0 == "HomeTeam" }, narrative: text,
                         time: time.trimmingCharacters(in: .whitespaces), score: score)
        }
        return stats
    }

    /// "#14 Rocky Mountain College" / "No. 4 Montana Tech" → bare school name.
    private static let liveMeta: Set<String> = ["Uni", "Name", "Position", "CurrentlyInGame", "PersonId", "Team"]

    /// Same order on every platform: known groups first, then the feed's order.
    private static let groupOrder = ["passing", "rushing", "receiving", "tackling", "sacks", "pass defense",
        "interceptions", "fumbles", "fumble returns", "field goals", "pats", "punting", "kickoffs", "kick returns",
        "punt returns", "scoring", "other", "batting", "hitting", "pitching", "fielding", "players", "attack",
        "serving", "blocking", "goalkeeping", "goalies"]

    static func groupRank(_ title: String) -> Int { groupOrder.firstIndex(of: title.lowercased()) ?? groupOrder.count }

    /// Live player tables for sports other than basketball, each with the
    /// feed's own column labels.
    static func playerGroups(_ groups: LenientDictionary<SidearmTeamStats.PlayerGroup>?,
                             order: FeedOrder = FeedOrder()) -> [BoxScore.PlayerGroup] {
        guard let all = groups?.values, all["Players"]?.key?["Fgam"] == nil else { return [] }
        var found: [(rank: Int, seq: Int, group: BoxScore.PlayerGroup)] = []
        for (id, g) in all {
            guard let key = g.key else { continue }
            let known = (order.fields[id] ?? []).filter { key[$0] != nil }
            let fields = (known + key.keys.filter { !known.contains($0) }.sorted()).filter { !liveMeta.contains($0) }
            guard !fields.isEmpty else { continue }
            let labels = fields.map { f -> String in
                let l = key[f]?.value.trimmingCharacters(in: .whitespaces) ?? ""
                return l.isEmpty ? f : l
            }
            var players: [BoxScore.PlayerLine] = []
            for row in g.values ?? [] {
                let name = row["Name"]?.value.trimmingCharacters(in: .whitespaces) ?? ""
                guard !name.isEmpty, name.lowercased() != "team" else { continue }
                let values = zip(labels, fields.map { row[$0]?.value.trimmingCharacters(in: .whitespaces) ?? "" })
                players.append(BoxScore.PlayerLine(
                    number: row["Uni"]?.value.trimmingCharacters(in: .whitespaces) ?? "",
                    name: BoxScore.displayName(name),
                    starter: row["Position"]?.value.trimmingCharacters(in: .whitespaces) == "*",
                    values: Dictionary(Array(values), uniquingKeysWith: { a, _ in a })))
            }
            guard !players.isEmpty else { continue }
            var unique: [String] = []
            for l in labels where !unique.contains(l) { unique.append(l) }
            let title = g.title?.trimmingCharacters(in: .whitespaces)
            let group = BoxScore.PlayerGroup(title: (title?.isEmpty ?? true) ? id : title!, labels: unique, players: players)
            found.append((groupRank(group.title), order.groups.firstIndex(of: id) ?? Int.max, group))
        }
        return found.sorted { ($0.rank, $0.seq, $0.group.title) < ($1.rank, $1.seq, $1.group.title) }.map(\.group)
    }

    private static let basketballFields = ["Minutes", "Fgam", "Tpam", "Ftma", "OffensiveRebounds",
        "DefensiveRebounds", "TotalRebounds", "Assists", "Steals", "Blocks", "Turnovers", "PersonalFouls", "Points"]

    /// Basketball's "Players" group, in the SIDEARM box score's columns
    /// (other sports' groups aren't mapped yet).
    static func playerLines(_ groups: LenientDictionary<SidearmTeamStats.PlayerGroup>?) -> ([String], [BoxScore.PlayerLine]) {
        guard let group = groups?["Players"], let key = group.key, key["Fgam"] != nil else { return ([], []) }
        let fields = basketballFields.filter { key[$0] != nil }
        var labels: [String] = []
        var players: [BoxScore.PlayerLine] = []
        for row in group.values ?? [] {
            let name = row["Name"]?.value.trimmingCharacters(in: .whitespaces) ?? ""
            guard !name.isEmpty, name.lowercased() != "team" else { continue }
            let line = BoxScore.sidearmColumns(fields.map { f in
                (f, row[f]?.value.trimmingCharacters(in: .whitespaces) ?? "")
            })
            if labels.isEmpty { labels = line.map(\.0) }
            players.append(BoxScore.PlayerLine(
                number: row["Uni"]?.value.trimmingCharacters(in: .whitespaces) ?? "",
                name: BoxScore.displayName(name),
                starter: row["Position"]?.value.trimmingCharacters(in: .whitespaces) == "*",
                values: Dictionary(line, uniquingKeysWith: { first, _ in first })))
        }
        return (labels, players)
    }

    static func cleanName(_ raw: String) -> String {
        raw.replacingOccurrences(of: "^\\s*(#\\d+|No\\.\\s*\\d+)\\s+", with: "", options: .regularExpression)
            .trimmingCharacters(in: .whitespaces)
    }

    // MARK: Matching the JSON to one of our games

    private static let feedDateFormatter: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "M/d/yyyy"
        f.timeZone = TimeZone(identifier: "America/Denver")
        return f
    }()

    /// The school's game.json always holds its *latest* game, so make sure it
    /// is this one: same day (±1 for late tips across time zones) and, when
    /// names line up, oriented the same way. Returns stats with away/home
    /// swapped to match the app's game when the stat crew flipped them.
    static func stats(_ stats: LiveGameStats, matching game: Game) -> LiveGameStats? {
        guard let raw = stats.gameDate, let day = feedDateFormatter.date(from: raw) else { return nil }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "America/Denver")!
        let gameDay = calendar.startOfDay(for: game.date)
        guard abs(day.timeIntervalSince(gameDay)) <= 36 * 3600 else { return nil }

        if namesMatch(stats.home.name, game.away.school.name) || namesMatch(stats.away.name, game.home.school.name) {
            var flipped = stats
            flipped.home = stats.away
            flipped.away = stats.home
            flipped.recentPlays = stats.recentPlays.map { play in
                var p = play
                p.isHome = play.isHome.map { !$0 }
                if let s = play.score {
                    p.score = s.split(separator: "-").reversed().joined(separator: "-")
                }
                return p
            }
            return flipped
        }
        return stats
    }

    static func namesMatch(_ a: String, _ b: String) -> Bool {
        func norm(_ s: String) -> String {
            cleanName(s).lowercased()
                .replacingOccurrences(of: "university of ", with: "")
                .replacingOccurrences(of: " university", with: "")
                .replacingOccurrences(of: " college", with: "")
                .trimmingCharacters(in: .whitespaces)
        }
        let x = norm(a), y = norm(b)
        guard !x.isEmpty, !y.isEmpty else { return false }
        return x == y || x.contains(y) || y.contains(x)
    }
}

// MARK: - Endpoints

enum SidearmLiveStats {

    /// Known member-school hosts → SIDEARM Stats folder (saves a page fetch).
    static let knownFolders: [String: String] = [
        "gobattlinbears.com": "rockymountain",
        "umwbulldogs.com": "montanawestern",
        "godiggers.com": "mtech",
        "dsubluehawks.com": "dickinsonstatend",
        "vcsuvikings.com": "vcsu",
        "jimmiepride.com": "uofjamestown",
    ]

    /// True for a school "…/sidearmstats/<sport>/…" live-stats link.
    static func isSidearmLink(_ url: URL) -> Bool {
        sportFolder(of: url) != nil
    }

    static func sportFolder(of url: URL) -> String? {
        let parts = url.path.split(separator: "/").map(String.init)
        guard let i = parts.firstIndex(where: { $0.lowercased() == "sidearmstats" }),
              i + 1 < parts.count else { return nil }
        return parts[i + 1]
    }

    static func host(of url: URL) -> String? {
        url.host?.lowercased().replacingOccurrences(of: "^www\\.", with: "", options: .regularExpression)
    }

    private static let folderCache = FolderCache()

    static func gameJSONURL(for statsURL: URL) async -> URL? {
        guard let sport = sportFolder(of: statsURL), let host = host(of: statsURL) else { return nil }
        var folder = knownFolders[host]
        if folder == nil { folder = await folderCache.folder(for: host, sport: sport) }
        guard let folder else { return nil }
        return URL(string: "https://sidearmstats.com/\(folder)/\(sport)/game.json?detail=full")
    }

    /// Fetches the school's current game file and checks it is this game.
    static func fetch(for game: Game) async -> LiveGameStats? {
        guard let link = game.liveStatsURL, let url = await gameJSONURL(for: link) else { return nil }
        var request = URLRequest(url: url)
        request.timeoutInterval = 10
        request.cachePolicy = .reloadIgnoringLocalCacheData
        guard let result = try? await URLSession.shared.data(for: request),
              (result.1 as? HTTPURLResponse)?.statusCode == 200,
              let stats = LiveStatsParser.parse(data: result.0)
        else { return nil }
        return LiveStatsParser.stats(stats, matching: game)
    }

    /// Reads `window.livestats_foldername` from a school's live-stats page.
    static func folderName(inPage html: String) -> String? {
        guard let r = html.range(of: "livestats_foldername\\s*=\\s*\"([^\"]+)\"", options: .regularExpression)
        else { return nil }
        let match = String(html[r])
        return match.split(separator: "\"").dropFirst().first.map(String.init)
    }

    actor FolderCache {
        private var folders: [String: String] = [:]

        func folder(for host: String, sport: String) async -> String? {
            if let f = folders[host] { return f }
            guard let page = URL(string: "https://\(host)/sidearmstats/\(sport)/summary") else { return nil }
            var request = URLRequest(url: page)
            request.timeoutInterval = 10
            guard let result = try? await URLSession.shared.data(for: request),
                  let f = SidearmLiveStats.folderName(inPage: String(decoding: result.0, as: UTF8.self))
            else { return nil }
            folders[host] = f
            return f
        }
    }
}

// MARK: - Overlaying live scores onto the schedule

extension LiveGameStats {
    /// Copies live score + clock onto a game so cards and the hero update.
    func apply(to game: Game) -> Game {
        var g = game
        guard hasStarted else { return g }
        if let s = away.score { g.away.score = s }
        if let s = home.score { g.home.score = s }
        g.period = statusText
        if isComplete { g.status = .finished }
        else { g.status = .live }
        return g
    }
}
