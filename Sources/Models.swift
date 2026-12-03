import Foundation

// MARK: - Sports

enum Sport: String, CaseIterable, Identifiable, Codable {
    case football = "Football"
    case mensBasketball = "Men's Basketball"
    case womensBasketball = "Women's Basketball"
    case volleyball = "Volleyball"
    case baseball = "Baseball"
    case softball = "Softball"
    case mensGolf = "Men's Golf"
    case womensGolf = "Women's Golf"
    case crossCountry = "Cross Country"
    case trackAndField = "Track & Field"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .football: return "football.fill"
        case .mensBasketball, .womensBasketball: return "basketball.fill"
        case .volleyball: return "volleyball.fill"
        case .baseball: return "baseball.fill"
        case .softball: return "figure.softball"
        case .mensGolf, .womensGolf: return "figure.golf"
        case .crossCountry: return "figure.run"
        case .trackAndField: return "figure.track.and.field"
        }
    }

    /// fcsports.org calendar path for this sport
    var calendarPath: String? {
        switch self {
        case .football: return "football"
        case .mensBasketball: return "mbball"
        case .womensBasketball: return "wbball"
        case .volleyball: return "wvball"
        case .baseball: return "baseball"
        case .softball: return "softball"
        case .mensGolf: return "mgolf"
        case .womensGolf: return "wgolf"
        case .crossCountry: return "mcross"
        case .trackAndField: return "mtrack"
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

    var hasLiveStats: Bool { liveStatsURL != nil }

    var title: String { "\(away.school.abbreviation) at \(home.school.abbreviation)" }
    var longTitle: String { "\(away.school.name) at \(home.school.name)" }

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
