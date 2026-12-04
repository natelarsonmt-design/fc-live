import Foundation

// MARK: - Sports

enum Sport: String, CaseIterable, Identifiable, Codable {
    case football = "Football"
    case mensBasketball = "Men's Basketball"
    case womensBasketball = "Women's Basketball"
    case volleyball = "Volleyball"
    case beachVolleyball = "Beach Volleyball"
    case mensSoccer = "Men's Soccer"
    case womensSoccer = "Women's Soccer"
    case baseball = "Baseball"
    case softball = "Softball"
    case wrestling = "Wrestling"
    case womensWrestling = "Women's Wrestling"
    case mensGolf = "Men's Golf"
    case womensGolf = "Women's Golf"
    case mensCrossCountry = "Men's Cross Country"
    case womensCrossCountry = "Women's Cross Country"
    /// Cascade lists men's and women's cross country as one sport.
    case crossCountry = "Cross Country"
    case mensIndoorTrack = "Men's Indoor Track"
    case womensIndoorTrack = "Women's Indoor Track"
    case mensOutdoorTrack = "Men's Outdoor Track"
    case womensOutdoorTrack = "Women's Outdoor Track"
    /// Cascade lists all of track & field as one sport.
    case trackAndField = "Track & Field"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .football: return "football.fill"
        case .mensBasketball, .womensBasketball: return "basketball.fill"
        case .volleyball: return "volleyball.fill"
        case .beachVolleyball: return "beach.umbrella.fill"
        case .mensSoccer, .womensSoccer: return "soccerball"
        case .baseball: return "baseball.fill"
        case .softball: return "figure.softball"
        case .wrestling, .womensWrestling: return "figure.wrestling"
        case .mensGolf, .womensGolf: return "figure.golf"
        case .mensCrossCountry, .womensCrossCountry, .crossCountry: return "figure.run"
        case .mensIndoorTrack, .womensIndoorTrack, .mensOutdoorTrack, .womensOutdoorTrack, .trackAndField:
            return "figure.track.and.field"
        }
    }

    /// Scored as a field of teams at a meet (place of N), not head to head:
    /// golf, cross country, track & field.
    var isMeetSport: Bool {
        switch self {
        case .mensGolf, .womensGolf, .mensCrossCountry, .womensCrossCountry, .crossCountry,
             .mensIndoorTrack, .womensIndoorTrack, .mensOutdoorTrack, .womensOutdoorTrack, .trackAndField:
            return true
        default:
            return false
        }
    }

    /// The sport for a SIDEARM shortname ("wrestling", "mcross", ...),
    /// including the shortnames some conference sites use instead.
    static func from(path: String?) -> Sport? {
        guard let path = path?.lowercased() else { return nil }
        return allCases.first { $0.calendarPath == path } ?? aliases[path]
    }

    /// Other shortnames NAIA conference sites use for these sports (Sun:
    /// "fb", "vball"; River States: "wbb", "wvb"; KCAC: "mwres", …).
    /// Same as Android's Sport.ALIASES.
    static let aliases: [String: Sport] = [
        "fb": .football, "wbb": .womensBasketball, "vball": .volleyball, "wvb": .volleyball,
        "beachvolleyball": .beachVolleyball, "mwres": .wrestling, "mwrestling": .wrestling,
        "wwrestling": .womensWrestling, "wwrest": .womensWrestling,
        "mitrackfield": .mensIndoorTrack, "witrackfield": .womensIndoorTrack,
    ]

    /// SIDEARM sport path (standings.aspx?path=…) on every conference site
    var calendarPath: String? {
        switch self {
        case .football: return "football"
        case .mensBasketball: return "mbball"
        case .womensBasketball: return "wbball"
        case .volleyball: return "wvball"
        case .beachVolleyball: return "wbvball"
        case .mensSoccer: return "msoc"
        case .womensSoccer: return "wsoc"
        case .baseball: return "baseball"
        case .softball: return "softball"
        case .wrestling: return "wrestling"
        case .womensWrestling: return "wwr"
        case .mensGolf: return "mgolf"
        case .womensGolf: return "wgolf"
        case .mensCrossCountry: return "mcross"
        case .womensCrossCountry: return "wcross"
        case .crossCountry: return "cross"
        case .mensIndoorTrack: return "mitrack"
        case .womensIndoorTrack: return "witrack"
        case .mensOutdoorTrack: return "mtrack"
        case .womensOutdoorTrack: return "wtrack"
        case .trackAndField: return "track"
        }
    }
}

// MARK: - Schools

struct School: Identifiable, Hashable, Codable {
    let id: String          // short key, e.g. "mtech"
    var name: String        // "Montana Tech"
    var nickname: String    // "Orediggers"
    var abbreviation: String // "MTECH"
    var colorHex: String    // primary color
    var secondaryHex: String
    var youtubeChannel: String? // streaming home
    var logoPath: String? = nil   // fcsports.org logo image path (live data)

    var initials: String {
        let words = name.split(separator: " ")
        return words.prefix(2).compactMap { $0.first.map(String.init) }.joined()
    }

    var logoURL: URL? {
        guard var path = logoPath, !path.isEmpty else { return nil }
        if path.hasPrefix("http") { return URL(string: path) }
        path = path.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? path
        return URL(string: "https://fcsports.org" + path)
    }
}

// MARK: - Games

enum GameStatus: String, Codable {
    case upcoming
    case live
    case finished
}

struct GameTeamSide: Hashable, Codable {
    var school: School
    var score: Int?
    var record: String?   // "11-1"
    var rank: Int?        // national ranking, e.g. 5
}

/// One team's line at a meet: "3rd of 11 Teams", or nil before results.
struct MeetEntry: Hashable, Codable {
    var school: School
    var result: String? = nil
}

struct Game: Identifiable, Hashable, Codable {
    let id: String
    var sport: Sport
    var home: GameTeamSide
    var away: GameTeamSide
    var date: Date
    var status: GameStatus
    var period: String?        // "2nd Half", "Q3 04:12", "Final"
    var venue: String?
    var videoURL: URL?         // YouTube stream or HLS
    var hlsURL: URL?           // direct HLS when available (plays natively)
    var statsURL: URL?         // PrestoSports/SIDEARM live stats
    var isConference: Bool = true
    var liveStatsURL: URL? = nil  // a SIDEARM Stats link from either team's feed row
    var postseason: String? = nil // "NAIA Football Championship Series"; nil = regular season
    var isExhibition: Bool = false
    /// Meet name for golf, cross country, track and wrestling tournaments (a
    /// field of teams, not a matchup); nil for head-to-head games.
    var meet: String? = nil
    /// Conference teams at the meet, best finish first.
    var entries: [MeetEntry] = []
    /// Listed by day, without a start time.
    var allDay: Bool = false

    var hasLiveStats: Bool { liveStatsURL != nil }
    var isPostseason: Bool { postseason != nil }
    var isMeet: Bool { meet != nil }

    var title: String { meet ?? "\(away.school.abbreviation) at \(home.school.abbreviation)" }
    var longTitle: String { meet ?? "\(away.school.name) at \(home.school.name)" }

    /// Plays in this game, or is entered in this meet.
    func involves(_ schoolID: String) -> Bool {
        home.school.id == schoolID || away.school.id == schoolID || entries.contains { $0.school.id == schoolID }
    }

    var isWatchable: Bool { videoURL != nil || hlsURL != nil }
}

// MARK: - News

struct NewsItem: Identifiable, Hashable, Codable {
    let id: String
    var headline: String
    var sport: Sport?
    var date: Date
    var summary: String
    var link: URL?
    var imageURL: URL?
}

// MARK: - Standings

struct StandingRow: Identifiable, Hashable, Codable {
    var id: String { school.id + division }
    var school: School
    var division: String      // "East", "West", or "" for single-table sports
    var conferenceRecord: String
    var overallRecord: String
    var rank: Int?            // national ranking
    var clinched: Bool = false
}

struct StandingsTable: Identifiable, Hashable, Codable {
    var id: String { "\(sport.rawValue)-\(season)" }
    var sport: Sport
    var season: String        // "2026-27"
    var rows: [StandingRow]

    var divisions: [String] {
        var seen: [String] = []
        for row in rows where !seen.contains(row.division) {
            seen.append(row.division)
        }
        return seen
    }
}

// MARK: - Live stat lines (game detail)

struct StatLine: Identifiable, Hashable, Codable {
    var id: String { label }
    var label: String   // "Field Goals", "Rebounds"
    var away: String
    var home: String
}

// MARK: - Seasons

/// Where a sport is in its NAIA / Frontier Conference year.
enum SeasonPhase: Int, Comparable {
    case off, early, regular, stretch, postseason

    static func < (a: SeasonPhase, b: SeasonPhase) -> Bool { a.rawValue < b.rawValue }

    /// How much a sport's games count for the spotlight in this phase.
    var weight: Double {
        switch self {
        case .off: return 0.4
        case .early: return 0.85
        case .regular: return 1.0
        case .stretch: return 1.15
        case .postseason: return 1.3
        }
    }
}

extension Sport {
    /// Baseline audience pull: football is the conference's marquee sport.
    var prominence: Double {
        switch self {
        case .football: return 100
        case .mensBasketball, .womensBasketball: return 70
        case .volleyball: return 55
        case .mensSoccer, .womensSoccer: return 50
        case .baseball, .softball: return 45
        case .wrestling: return 40
        case .womensWrestling, .beachVolleyball: return 35
        default: return 30
        }
    }

    /// Approximate NAIA calendar (month, day) windows. The feed's own
    /// postseason flag still decides which games are playoff games; this only
    /// says which sports are "in the air" at a given time of year.
    private var phaseWindows: [(from: (Int, Int), to: (Int, Int), phase: SeasonPhase)] {
        switch self {
        case .football:
            return [((8, 1), (8, 24), .early), ((8, 25), (10, 31), .regular),
                    ((11, 1), (11, 20), .stretch), ((11, 21), (12, 21), .postseason)]
        case .volleyball:
            return [((8, 15), (9, 10), .early), ((9, 11), (10, 31), .regular),
                    ((11, 1), (11, 25), .stretch), ((11, 26), (12, 10), .postseason)]
        case .mensSoccer, .womensSoccer:
            return [((8, 20), (9, 10), .early), ((9, 11), (10, 25), .regular),
                    ((10, 26), (11, 12), .stretch), ((11, 13), (12, 10), .postseason)]
        case .mensBasketball, .womensBasketball:
            return [((10, 25), (11, 30), .early), ((12, 1), (1, 31), .regular),
                    ((2, 1), (2, 25), .stretch), ((2, 26), (3, 25), .postseason)]
        case .baseball, .softball:
            return [((2, 1), (2, 28), .early), ((3, 1), (4, 20), .regular),
                    ((4, 21), (5, 10), .stretch), ((5, 11), (6, 10), .postseason)]
        case .beachVolleyball:
            return [((3, 1), (3, 15), .early), ((3, 16), (4, 15), .regular),
                    ((4, 16), (4, 25), .stretch), ((4, 26), (5, 10), .postseason)]
        case .wrestling, .womensWrestling:
            return [((11, 1), (11, 30), .early), ((12, 1), (1, 31), .regular),
                    ((2, 1), (2, 20), .stretch), ((2, 21), (3, 15), .postseason)]
        case .mensCrossCountry, .womensCrossCountry, .crossCountry:
            return [((8, 25), (9, 20), .early), ((9, 21), (10, 25), .regular),
                    ((10, 26), (11, 5), .stretch), ((11, 6), (11, 22), .postseason)]
        case .mensIndoorTrack, .womensIndoorTrack:
            return [((12, 1), (12, 31), .early), ((1, 1), (2, 15), .regular),
                    ((2, 16), (2, 25), .stretch), ((2, 26), (3, 10), .postseason)]
        case .mensOutdoorTrack, .womensOutdoorTrack:
            return [((3, 1), (3, 25), .early), ((3, 26), (4, 20), .regular),
                    ((4, 21), (5, 10), .stretch), ((5, 11), (5, 31), .postseason)]
        case .trackAndField:
            return [((12, 1), (1, 31), .early), ((2, 1), (4, 20), .regular),
                    ((4, 21), (5, 10), .stretch), ((5, 11), (5, 31), .postseason)]
        case .mensGolf, .womensGolf:
            return [((8, 25), (10, 31), .regular), ((3, 1), (4, 30), .regular),
                    ((5, 1), (5, 25), .postseason)]
        default:
            return []
        }
    }

    func seasonPhase(on date: Date) -> SeasonPhase {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: "America/Denver")!
        let c = cal.dateComponents([.month, .day], from: date)
        let today = (c.month ?? 1) * 100 + (c.day ?? 1)
        if phaseWindows.isEmpty { return .regular }
        for w in phaseWindows {
            let from = w.from.0 * 100 + w.from.1, to = w.to.0 * 100 + w.to.1
            let inside = from <= to ? (from...to).contains(today) : (today >= from || today <= to)
            if inside { return w.phase }
        }
        return .off
    }
}

/// A playoff event row on Home.
struct PostseasonEvent: Identifiable, Hashable {
    var name: String
    var games: [Game]
    var id: String { name }
}

// MARK: - Spotlight (what Home features)

/// Ranks games for the Home hero and row order, ESPN-style: playoff games
/// and the sport that's peaking this time of year lead, live games jump
/// up, and nearer games beat ones further out.
enum Spotlight {

    /// How far ahead / back a game can still be featured.
    static let upcomingWindow: TimeInterval = 10 * 86400
    static let finalsWindow: TimeInterval = 3 * 86400

    static func score(_ game: Game, now: Date = Date(), favorites: Set<String> = []) -> Double? {
        let hours = game.date.timeIntervalSince(now) / 3600

        var s = game.sport.prominence * game.sport.seasonPhase(on: now).weight

        switch game.status {
        case .live:
            s += 220
        case .upcoming:
            guard hours * 3600 <= upcomingWindow else { return nil }
            s -= max(hours, 0) * 1.2                 // ~29 points per day out
        case .finished:
            guard -hours * 3600 <= finalsWindow else { return nil }
            s -= 80 + max(-hours, 0) * 1.5           // results sit behind what's next
        }

        if game.isPostseason { s += 300 }
        if game.isExhibition { s -= 40 }
        // A regular-season meet has no matchup or video to lead Home with.
        if game.isMeet && !game.isPostseason { s -= 45 }
        if game.isConference { s += 20 }
        for rank in [game.home.rank, game.away.rank].compactMap({ $0 }) where rank <= 25 {
            s += Double(26 - rank)                   // #1 adds 25, #25 adds 1
        }
        if favorites.contains(where: game.involves) {
            s += 120
        }
        return s
    }

    /// Spotlight order (best first) of games still eligible to be featured.
    static func ranked(_ games: [Game], now: Date = Date(), favorites: Set<String> = []) -> [Game] {
        games.compactMap { g in score(g, now: now, favorites: favorites).map { (g, $0) } }
            .sorted { $0.1 != $1.1 ? $0.1 > $1.1 : $0.0.date < $1.0.date }
            .map(\.0)
    }

    static func featured(_ games: [Game], now: Date = Date(), favorites: Set<String> = []) -> Game? {
        ranked(games, now: now, favorites: favorites).first
            ?? games.first { $0.status == .live }
            ?? games.filter { $0.status == .upcoming }.min { $0.date < $1.date }
            ?? games.filter { $0.status == .finished }.max { $0.date < $1.date }
    }

    /// One row per postseason event with something live, ahead, or just
    /// decided: live first, then upcoming by date, then results newest first.
    static func postseasonEvents(_ games: [Game], now: Date = Date()) -> [PostseasonEvent] {
        let window = games.filter { g in
            guard g.isPostseason else { return false }
            let delta = g.date.timeIntervalSince(now)
            return delta >= -10 * 86400 && delta <= 21 * 86400
        }
        let grouped = Dictionary(grouping: window) { $0.postseason ?? "Postseason" }
        func order(_ g: Game) -> Int { g.status == .live ? 0 : (g.status == .upcoming ? 1 : 2) }
        return grouped
            .filter { $0.value.contains { $0.status != .finished } || $0.value.contains { now.timeIntervalSince($0.date) < 4 * 86400 } }
            .map { name, games in
                PostseasonEvent(name: name, games: games.sorted { a, b in
                    if order(a) != order(b) { return order(a) < order(b) }
                    return order(a) == 2 ? a.date > b.date : a.date < b.date
                })
            }
            .sorted { a, b in
                let sa = a.games.compactMap { score($0, now: now) }.max() ?? -.infinity
                let sb = b.games.compactMap { score($0, now: now) }.max() ?? -.infinity
                return sa > sb
            }
    }

    /// Sports in the order the scoreboard should offer them: postseason
    /// sports first, then by season phase and prominence.
    static func sportOrder(_ games: [Game], now: Date = Date()) -> [Sport] {
        let sports = Set(games.map(\.sport))
        let inPlayoffs = Set(games.filter { $0.isPostseason && $0.status != .finished }.map(\.sport))
        return sports.sorted { a, b in
            let pa = inPlayoffs.contains(a), pb = inPlayoffs.contains(b)
            if pa != pb { return pa }
            let wa = a.prominence * a.seasonPhase(on: now).weight
            let wb = b.prominence * b.seasonPhase(on: now).weight
            if wa != wb { return wa > wb }
            return a.rawValue < b.rawValue
        }
    }
}

// MARK: - Doubleheaders
//
// Frontier conference basketball is usually a doubleheader: the women's and
// men's teams of the same two schools play back to back in the same gym.

extension Sport {
    /// The sport that shares a doubleheader with this one, if any.
    var doubleheaderPartner: Sport? {
        switch self {
        case .mensBasketball: return .womensBasketball
        case .womensBasketball: return .mensBasketball
        default: return nil
        }
    }
}

extension Game {
    /// True when `other` is the other half of this game's doubleheader:
    /// partner sport, same home school (same gym), same opponent, same day.
    func isDoubleheaderPartner(of other: Game, calendar: Calendar = .current) -> Bool {
        guard other.id != id,
              let partner = sport.doubleheaderPartner, other.sport == partner,
              other.home.school.id == home.school.id,
              other.away.school.id == away.school.id
        else { return false }
        return calendar.isDate(date, inSameDayAs: other.date)
    }
}

enum Doubleheader {
    /// Both games of `game`'s doubleheader in tip-off order, or nil when it
    /// is a single game.
    static func pair(for game: Game, in games: [Game], calendar: Calendar = .current) -> [Game]? {
        guard let other = games.first(where: { game.isDoubleheaderPartner(of: $0, calendar: calendar) })
        else { return nil }
        let mine = games.first { $0.id == game.id } ?? game
        // Tip-off order; women's first on a tie (the usual Frontier order).
        return [mine, other].sorted {
            $0.date != $1.date ? $0.date < $1.date : $0.sport == .womensBasketball
        }
    }
}
