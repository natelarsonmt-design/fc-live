import Foundation

/// One conference's offline demo data.
struct SampleSet {
    let schools: [School]
    let games: [Game]
    let news: [NewsItem]
    let standings: [StandingsTable]
}

extension SampleData {
    /// Frontier demo data as a set.
    static var frontierSet: SampleSet { SampleSet(schools: schools, games: allGames, news: news, standings: standings) }

    /// Conferences with bundled demo games (sample mode only).
    private static let demoSets: [String: () -> SampleSet] = [
        Conferences.frontier.id: { frontierSet },
        Conferences.cascade.id: { CascadeSample.set },
    ]

    /// A conference's schools, plus its demo games where it has them. Every
    /// other conference's schools are in NAIASample (no demo games).
    static func set(for conference: Conference) -> SampleSet {
        demoSets[conference.id]?()
            ?? SampleSet(schools: NAIASample.schools[conference.id] ?? [], games: [], news: [], standings: [])
    }
}

// Cascade Collegiate Conference demo data (same as android/.../CascadeSample.kt).
// Standings are the real early-December 2026 tables from cascadeconference.org;
// games follow that week's slate (NAIA volleyball nationals in Sioux City,
// conference basketball openers, NAIA soccer) with sample scores.

enum CascadeSample {
    private typealias S = SampleData

    static let bushnell = School(id: "bushnell", name: "Bushnell", nickname: "Beacons", abbreviation: "BU", colorHex: "004B87", secondaryHex: "F2A900", youtubeChannel: nil)
    static let corban = School(id: "corban", name: "Corban", nickname: "Warriors", abbreviation: "CRB", colorHex: "002D72", secondaryHex: "C99700", youtubeChannel: nil)
    static let evergreen = School(id: "tesc", name: "Evergreen", nickname: "Geoducks", abbreviation: "TESC", colorHex: "00573F", secondaryHex: "A2AAAD", youtubeChannel: nil)
    static let lcState = School(id: "lcsc", name: "Lewis-Clark State", nickname: "Warriors", abbreviation: "LCSC", colorHex: "002F6C", secondaryHex: "C8102E", youtubeChannel: nil)
    static let northwest = School(id: "nu", name: "Northwest", nickname: "Eagles", abbreviation: "NU", colorHex: "1C3F94", secondaryHex: "F2B01E", youtubeChannel: nil)
    static let oregonTech = School(id: "oit", name: "Oregon Tech", nickname: "Owls", abbreviation: "OIT", colorHex: "003865", secondaryHex: "FFC72C", youtubeChannel: nil)
    static let wallaWalla = School(id: "wwu", name: "Walla Walla", nickname: "Wolves", abbreviation: "WWU", colorHex: "00205B", secondaryHex: "B9975B", youtubeChannel: nil)
    static let warnerPacific = School(id: "wpc", name: "Warner Pacific", nickname: "Knights", abbreviation: "WPC", colorHex: "00539B", secondaryHex: "8DC63F", youtubeChannel: nil)

    /// 11 full members, then the three Frontier schools that play Cascade
    /// soccer and Simpson (beach volleyball).
    static let schools: [School] = [
        bushnell, S.collegeOfIdaho, corban, S.easternOregon, evergreen, lcState,
        northwest, oregonTech, S.southernOregon, wallaWalla, warnerPacific,
        S.carroll, S.providence, S.rockyMountain, S.simpson,
    ]

    private static func opp(_ name: String, _ abbr: String, _ color: String = "3D4759") -> School {
        School(id: "opp-" + name.lowercased().replacingOccurrences(of: " ", with: "-"), name: name, nickname: "",
               abbreviation: abbr, colorHex: color, secondaryHex: "9EA2A2", youtubeChannel: nil)
    }

    private static let cumberlands = opp("Cumberlands", "UC", "6A1F44")
    private static let taylor = opp("Taylor", "TAY", "4B2E83")
    private static let midland = opp("Midland", "MID", "E87722")
    private static let ottawaAZ = opp("Ottawa (Ariz.)", "OUAZ", "000000")
    private static let centralMethodist = opp("Central Methodist", "CMU", "4B2E83")
    private static let tennWesleyan = opp("Tennessee Wesleyan", "TWU", "582C83")
    private static let okWesleyan = opp("Oklahoma Wesleyan", "OKWU", "B3121B")

    private static let vbNationals = "NAIA Volleyball Championships"
    private static let siouxCity = "NAIA Championships · Sioux City, Iowa"
    private static let naiaNetwork = URL(string: "https://naianetwork.com")

    private static func at(_ dayOffset: Int, _ hour: Int, _ minute: Int = 0) -> Date {
        let cal = Calendar.current
        let base = cal.date(byAdding: .day, value: dayOffset, to: cal.startOfDay(for: Date()))!
        return cal.date(bySettingHour: min(max(hour, 0), 23), minute: minute, second: 0, of: base)!
    }

    private static var hourNow: Int { Calendar.current.component(.hour, from: Date()) }

    private static func side(_ school: School, _ score: Int? = nil, _ record: String? = nil, rank: Int? = nil) -> GameTeamSide {
        GameTeamSide(school: school, score: score, record: record, rank: rank)
    }

    static var games: [Game] {
        [
            // Live: NAIA volleyball nationals, pool play
            Game(id: "c-live-vb-sou-lcsc", sport: .volleyball,
                 home: side(lcState, 1, "22-9"), away: side(S.southernOregon, 1, "25-10"),
                 date: at(0, max(hourNow - 1, 0)), status: .live, period: "3rd Set", venue: siouxCity,
                 videoURL: naiaNetwork, hlsURL: nil, statsURL: nil, isConference: false, postseason: vbNationals),
            Game(id: "c-live-vb-cofi-uc", sport: .volleyball,
                 home: side(cumberlands, 0), away: side(S.collegeOfIdaho, 2, "27-3"),
                 date: at(0, max(hourNow - 1, 0), 15), status: .live, period: "3rd Set", venue: siouxCity,
                 videoURL: naiaNetwork, hlsURL: nil, statsURL: nil, isConference: false, postseason: vbNationals),

            // Upcoming
            Game(id: "c-u1", sport: .volleyball, home: side(S.collegeOfIdaho, nil, "27-3"), away: side(taylor),
                 date: at(1, 12), status: .upcoming, period: nil, venue: siouxCity,
                 videoURL: naiaNetwork, hlsURL: nil, statsURL: nil, isConference: false, postseason: vbNationals),
            Game(id: "c-u2", sport: .volleyball, home: side(S.southernOregon, nil, "25-10"), away: side(corban, nil, "25-9", rank: 4),
                 date: at(1, 12), status: .upcoming, period: nil, venue: siouxCity,
                 videoURL: naiaNetwork, hlsURL: nil, statsURL: nil, isConference: false, postseason: vbNationals),
            Game(id: "c-u3", sport: .volleyball, home: side(S.easternOregon, nil, "34-2"), away: side(midland),
                 date: at(1, 15, 30), status: .upcoming, period: nil, venue: siouxCity,
                 videoURL: naiaNetwork, hlsURL: nil, statsURL: nil, isConference: false, postseason: vbNationals),
            Game(id: "c-u4", sport: .womensSoccer, home: side(S.collegeOfIdaho, nil, "20-3"), away: side(centralMethodist),
                 date: at(1, 10), status: .upcoming, period: nil, venue: "NAIA Championships · Decatur, Ala.",
                 videoURL: nil, hlsURL: nil, statsURL: nil, isConference: false, postseason: "NAIA Women's Soccer Championships"),
            Game(id: "c-u5", sport: .womensBasketball, home: side(wallaWalla, nil, "0-5"), away: side(S.collegeOfIdaho, nil, "2-5"),
                 date: at(1, 12), status: .upcoming, period: nil, venue: "College Place, Wash.",
                 videoURL: nil, hlsURL: nil, statsURL: nil),
            Game(id: "c-u6", sport: .mensBasketball, home: side(wallaWalla, nil, "0-7"), away: side(S.collegeOfIdaho, nil, "7-1"),
                 date: at(1, 14), status: .upcoming, period: nil, venue: "College Place, Wash.",
                 videoURL: nil, hlsURL: nil, statsURL: nil),
            Game(id: "c-u7", sport: .womensBasketball, home: side(lcState, nil, "5-3"), away: side(S.easternOregon, nil, "4-4"),
                 date: at(1, 17, 30), status: .upcoming, period: nil, venue: "Lewiston, Idaho",
                 videoURL: nil, hlsURL: nil, statsURL: nil),
            Game(id: "c-u8", sport: .mensBasketball, home: side(lcState, nil, "5-3"), away: side(S.easternOregon, nil, "6-1"),
                 date: at(1, 19, 30), status: .upcoming, period: nil, venue: "Lewiston, Idaho",
                 videoURL: nil, hlsURL: nil, statsURL: nil),
            Game(id: "c-u9", sport: .mensBasketball, home: side(bushnell, nil, "4-5"), away: side(warnerPacific, nil, "2-3"),
                 date: at(2, 18), status: .upcoming, period: nil, venue: "Eugene, Ore.",
                 videoURL: URL(string: "https://www.youtube.com/@BushnellBeacons/streams"), hlsURL: nil, statsURL: nil),
            // Wrestling: a conference dual, scored head to head
            Game(id: "c-u10", sport: .wrestling, home: side(S.southernOregon, nil, "3-1"), away: side(corban, nil, "2-2"),
                 date: at(2, 19), status: .upcoming, period: nil, venue: "McNeal Pavilion, Ashland",
                 videoURL: nil, hlsURL: nil, statsURL: nil),
            S.meet(id: "c-m1", sport: .womensWrestling, name: "Southern Oregon Open", date: at(4, 12), status: .upcoming,
                   entries: [MeetEntry(school: S.southernOregon), MeetEntry(school: corban)], venue: "Ashland, Ore."),

            // Finals
            Game(id: "c-f1", sport: .volleyball, home: side(S.easternOregon, 3, "34-2"), away: side(ottawaAZ, 0),
                 date: at(-1, 16, 30), status: .finished, period: "Final", venue: siouxCity,
                 videoURL: naiaNetwork, hlsURL: nil, statsURL: nil, isConference: false, postseason: vbNationals),
            Game(id: "c-f2", sport: .volleyball, home: side(lcState, 3, "22-9"), away: side(corban, 1, "25-9", rank: 4),
                 date: at(-1, 13), status: .finished, period: "Final", venue: siouxCity,
                 videoURL: naiaNetwork, hlsURL: nil, statsURL: nil, isConference: false, postseason: vbNationals),
            // Conference openers at Corban: a women's/men's doubleheader
            Game(id: "c-f3", sport: .womensBasketball, home: side(corban, 68, "6-2"), away: side(bushnell, 51, "2-6"),
                 date: at(-2, 17, 30), status: .finished, period: "Final", venue: "Salem, Ore.",
                 videoURL: nil, hlsURL: nil, statsURL: nil),
            Game(id: "c-f4", sport: .mensBasketball, home: side(corban, 70, "3-4"), away: side(bushnell, 72, "4-5"),
                 date: at(-2, 19, 30), status: .finished, period: "Final", venue: "Salem, Ore.",
                 videoURL: nil, hlsURL: nil, statsURL: nil),
            Game(id: "c-f5", sport: .womensSoccer, home: side(tennWesleyan, 0), away: side(S.collegeOfIdaho, 3, "20-3"),
                 date: at(-3, 13), status: .finished, period: "Final", venue: "NAIA Championships · Decatur, Ala.",
                 videoURL: nil, hlsURL: nil, statsURL: nil, isConference: false, postseason: "NAIA Women's Soccer Championships"),
            Game(id: "c-f6", sport: .mensSoccer, home: side(okWesleyan, 1), away: side(S.rockyMountain, 1, "14-0-5"),
                 date: at(-3, 13), status: .finished, period: "Final", venue: "NAIA Championships · Orange Beach, Ala.",
                 videoURL: nil, hlsURL: nil, statsURL: nil, isConference: false, postseason: "NAIA Men's Soccer Championships"),
            // A wrestling tournament: team finishes, not a score
            S.meet(id: "c-m2", sport: .wrestling, name: "Clackamas Open", date: at(-4, 12), status: .finished,
                   entries: [MeetEntry(school: S.southernOregon, result: "2nd of 12 Teams"),
                             MeetEntry(school: corban, result: "5th of 12 Teams")],
                   venue: "Oregon City, Ore."),
        ]
    }

    static var news: [NewsItem] {
        [
        NewsItem(id: "c-n1", headline: "Eastern Oregon Sweeps Ottawa to Open Pool Play at Volleyball Nationals", sport: .volleyball, date: at(-1, 20),
                 summary: "The Mountaineers dropped just 41 points across three sets in Sioux City."),
        NewsItem(id: "c-n2", headline: "LC State Takes Down No. 4 Corban on the National Stage", sport: .volleyball, date: at(-1, 17),
                 summary: "The Warriors won in four to grab the early lead in their pool."),
        NewsItem(id: "c-n3", headline: "Bushnell's Late Three Edges Corban in Men's Basketball Opener", sport: .mensBasketball, date: at(-2, 22),
                 summary: "The Beacons hit the go-ahead shot in the final seconds to start Cascade play 1-0."),
        NewsItem(id: "c-n4", headline: "Corban Women's Defense Holds Bushnell in Cascade Opener", sport: .womensBasketball, date: at(-2, 20),
                 summary: "The Warriors held the Beacons to 51 points at home."),
        NewsItem(id: "c-n5", headline: "College of Idaho Women's Soccer Advances at the NAIA Championships", sport: .womensSoccer, date: at(-3, 18),
                 summary: "The Yotes shut out Tennessee Wesleyan 3-0 in Decatur."),
        NewsItem(id: "c-n6", headline: "Cascade Basketball Season Previews", sport: .mensBasketball, date: at(-2, 9),
                 summary: "College of Idaho and Corban are picked to lead the men's and women's races."),
        ]
    }

    private static func row(_ school: School, _ conf: String, _ overall: String, clinched: Bool = false) -> StandingRow {
        StandingRow(school: school, division: "", conferenceRecord: conf, overallRecord: overall, rank: nil, clinched: clinched)
    }

    static let standings: [StandingsTable] = [
        StandingsTable(sport: .mensBasketball, season: "2026-27", rows: [
            row(bushnell, "1-0", "4-5"), row(S.collegeOfIdaho, "0-0", "7-1"), row(S.easternOregon, "0-0", "6-1"),
            row(oregonTech, "0-0", "6-2"), row(S.southernOregon, "0-0", "6-2"), row(lcState, "0-0", "5-3"),
            row(northwest, "0-0", "3-2"), row(corban, "0-1", "3-4"), row(warnerPacific, "0-0", "2-3"),
            row(evergreen, "0-0", "0-0"), row(wallaWalla, "0-0", "0-7"),
        ]),
        StandingsTable(sport: .womensBasketball, season: "2026-27", rows: [
            row(corban, "1-0", "6-2"), row(oregonTech, "0-0", "5-2"), row(northwest, "0-0", "4-2"),
            row(lcState, "0-0", "5-3"), row(S.easternOregon, "0-0", "4-4"), row(S.southernOregon, "0-0", "4-4"),
            row(S.collegeOfIdaho, "0-0", "2-5"), row(bushnell, "0-1", "2-6"), row(evergreen, "0-0", "1-4"),
            row(warnerPacific, "0-0", "1-5"), row(wallaWalla, "0-0", "0-5"),
        ]),
        StandingsTable(sport: .volleyball, season: "2026", rows: [
            row(S.collegeOfIdaho, "18-2", "26-3", clinched: true), row(S.easternOregon, "18-2", "33-2", clinched: true), row(corban, "16-4", "25-8"),
            row(S.southernOregon, "13-7", "24-10"), row(lcState, "12-8", "21-9"), row(bushnell, "12-8", "18-12"),
            row(oregonTech, "9-11", "15-14"), row(wallaWalla, "5-15", "5-18"), row(northwest, "5-15", "9-20"),
            row(evergreen, "2-18", "3-21"), row(warnerPacific, "0-20", "0-21"),
        ]),
        StandingsTable(sport: .mensSoccer, season: "2026", rows: [
            row(S.rockyMountain, "11-0-1", "14-0-5", clinched: true), row(S.carroll, "8-3-1", "9-6-2"), row(S.southernOregon, "7-3-2", "13-4-3"),
            row(S.easternOregon, "6-2-4", "10-4-6"), row(S.collegeOfIdaho, "6-2-4", "6-6-5"), row(bushnell, "6-3-3", "10-4-5"),
            row(oregonTech, "4-5-3", "7-5-7"), row(warnerPacific, "4-7-1", "6-9-3"), row(wallaWalla, "3-6-3", "3-9-3"),
            row(evergreen, "3-8-1", "5-8-3"), row(corban, "2-6-4", "5-6-4"), row(S.providence, "2-9-1", "2-11-1"),
            row(northwest, "2-10", "4-12-1"),
        ]),
        StandingsTable(sport: .womensSoccer, season: "2026", rows: [
            row(S.collegeOfIdaho, "10-2", "19-3", clinched: true), row(S.southernOregon, "8-2-2", "12-3-6"), row(S.rockyMountain, "8-4", "8-8-2"),
            row(S.easternOregon, "8-4", "13-6-1"), row(northwest, "8-4", "9-7"), row(S.carroll, "6-2-4", "7-4-7"),
            row(corban, "5-5-2", "7-9-3"), row(bushnell, "5-6-1", "6-8-3"), row(warnerPacific, "4-5-3", "5-6-4"),
            row(S.providence, "4-8", "4-11"), row(oregonTech, "2-7-3", "5-9-3"), row(evergreen, "1-9-2", "1-10-3"),
            row(wallaWalla, "0-11-1", "0-12-1"),
        ]),
        // Last spring's final table (real, cascadeconference.org)
        StandingsTable(sport: .beachVolleyball, season: "2026", rows: [
            row(S.southernOregon, "14-1", "24-3", clinched: true), row(corban, "13-2", "28-8"),
            row(S.collegeOfIdaho, "7-8", "7-10"), row(bushnell, "7-8", "9-14"),
            row(northwest, "4-11", "4-11"), row(S.simpson, "0-15", "0-21"),
        ]),
    ]

    static var set: SampleSet { SampleSet(schools: schools, games: games, news: news, standings: standings) }
}
