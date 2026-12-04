import Foundation

// MARK: - Conferences
//
// Homestand Live covers small-college conferences one at a time. Each runs
// the same SIDEARM site platform, so the same feeds (calendar JSON, standings
// pages, RSS) work for every conference once its schools are mapped.
// Keep in step with android/.../model/Conference.kt and docs/preview.js.

struct Conference: Identifiable, Hashable {
    let id: String
    let name: String
    let shortName: String
    let abbreviation: String
    /// The conference website, e.g. "fcsports.org".
    let host: String
    let region: String
    let colorHex: String
    let timeZone: TimeZone
    /// Feed school_id → app school id.
    let schoolIDs: [Int: String]
    /// Schools that play every conference sport.
    let fullMembers: Set<String>
    /// Schools that play only some of this conference's sports.
    let affiliates: [String: Set<Sport>]
    /// "Football affiliates", "Soccer affiliates".
    let affiliateLabel: String
    /// Sports with a standings page on the conference site (standings.aspx?path=).
    let standingsSports: [Sport]

    var baseURL: URL { URL(string: "https://\(host)")! }

    static func == (a: Conference, b: Conference) -> Bool { a.id == b.id }
    func hash(into hasher: inout Hasher) { hasher.combine(id) }
}

enum Conferences {
    static let frontier = Conference(
        id: "frontier",
        name: "Frontier Conference",
        shortName: "Frontier",
        abbreviation: "FC",
        host: "fcsports.org",
        region: "Montana · Idaho · Oregon · the Dakotas",
        colorHex: "1F4E8C",
        timeZone: TimeZone(identifier: "America/Denver")!,
        schoolIDs: [
            1: "cofi", 2: "carroll", 3: "umw", 4: "uprov", 6: "rocky",
            7: "eou", 8: "mtech", 9: "sou", 11: "msun", 13: "acu",
            14: "bell", 15: "dakst", 16: "bsc", 17: "dsu", 18: "msu",
            19: "vcsu", 20: "simpson",
        ],
        fullMembers: ["bell", "bsc", "carroll", "dakst", "dsu", "msu", "mtech", "umw", "msun", "uprov", "rocky", "vcsu"],
        affiliates: Dictionary(uniqueKeysWithValues: ["acu", "cofi", "eou", "simpson", "sou"].map { ($0, Set([Sport.football])) }),
        affiliateLabel: "Football affiliates",
        standingsSports: [.football, .mensBasketball, .womensBasketball, .volleyball, .baseball, .softball]
    )

    static let cascade = Conference(
        id: "cascade",
        name: "Cascade Collegiate Conference",
        shortName: "Cascade",
        abbreviation: "CCC",
        host: "cascadeconference.org",
        region: "Oregon · Washington · Idaho",
        colorHex: "2E7D5B",
        timeZone: TimeZone(identifier: "America/Los_Angeles")!,
        schoolIDs: [
            3: "wpc", 4: "nu", 6: "oit", 7: "sou", 8: "eou", 9: "tesc",
            10: "corban", 11: "cofi", 18: "lcsc", 21: "wwu", 22: "carroll",
            23: "rocky", 35: "bushnell",
        ],
        fullMembers: ["bushnell", "cofi", "corban", "eou", "tesc", "lcsc", "nu", "oit", "sou", "wwu", "wpc"],
        affiliates: Dictionary(uniqueKeysWithValues: ["carroll", "rocky", "uprov"].map { ($0, Set([Sport.mensSoccer, .womensSoccer])) })
            .merging(["simpson": [.beachVolleyball]]) { a, _ in a },
        affiliateLabel: "Soccer & beach volleyball affiliates",
        standingsSports: [.volleyball, .mensSoccer, .womensSoccer, .mensBasketball, .womensBasketball,
                          .baseball, .softball, .beachVolleyball]
    )

    /// Every conference with live data, in wheel order.
    static let all: [Conference] = [frontier, cascade]

    static func byID(_ id: String?) -> Conference? { all.first { $0.id == id } }

    /// True for a link on any covered conference's own site (box scores).
    static func isConferenceSite(_ url: URL) -> Bool {
        guard let host = url.host else { return false }
        return all.contains { host.hasSuffix($0.host) }
    }
}

/// What this build of the app offers. Keep in step with Android's Edition
/// (model/Conference.kt).
///
/// Store version 1 is the Frontier Conference only. The all-NAIA version
/// lists every conference here; the conference wheel comes back by itself
/// once there is more than one.
enum Edition {
    static let conferences: [Conference] = [Conferences.frontier]

    /// Bundled sample games fill the screens until live data arrives (handy
    /// for demos). Off for store builds, so nobody ever sees made-up results
    /// for real schools; the screens say "Loading…" or "Couldn't connect".
    static let sampleGames = false

    /// More than one conference: launch shows the wheel, Home can switch.
    static var picksConference: Bool { conferences.count > 1 }

    /// The saved conference if this build still offers it, else the first.
    static func conference(_ id: String?) -> Conference {
        conferences.first { $0.id == id } ?? conferences[0]
    }
}
