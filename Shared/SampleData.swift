import Foundation

// Offline demo data mirroring the real Frontier Conference
// (fcsports.org, 2026-27 season) so every screen renders without network.

enum SampleData {

    // MARK: Schools

    static let montanaTech = School(id: "mtech", name: "Montana Tech", nickname: "Orediggers", abbreviation: "MTECH", colorHex: "1E5945", secondaryHex: "B3A369", youtubeChannel: "https://www.youtube.com/@MontanaTechAthletics/streams")
    static let carroll = School(id: "carroll", name: "Carroll", nickname: "Fighting Saints", abbreviation: "CARR", colorHex: "5E2129", secondaryHex: "C9A26B", youtubeChannel: "https://www.youtube.com/@carrollathletics")
    static let collegeOfIdaho = School(id: "cofi", name: "College of Idaho", nickname: "Yotes", abbreviation: "C of I", colorHex: "4B2E83", secondaryHex: "F2B01E", youtubeChannel: nil)
    static let easternOregon = School(id: "eou", name: "Eastern Oregon", nickname: "Mountaineers", abbreviation: "EOU", colorHex: "00335B", secondaryHex: "F2B01E", youtubeChannel: nil)
    static let rockyMountain = School(id: "rocky", name: "Rocky Mountain", nickname: "Battlin' Bears", abbreviation: "RMC", colorHex: "006341", secondaryHex: "FFFFFF", youtubeChannel: "https://gobattlinbears.com")
    static let montanaWestern = School(id: "umw", name: "Montana Western", nickname: "Bulldogs", abbreviation: "UMW", colorHex: "A6192E", secondaryHex: "0B1220", youtubeChannel: nil)
    static let msuNorthern = School(id: "msun", name: "MSU-Northern", nickname: "Lights", abbreviation: "MSUN", colorHex: "6A1F44", secondaryHex: "C9A26B", youtubeChannel: nil)
    static let providence = School(id: "uprov", name: "Providence", nickname: "Argos", abbreviation: "UP", colorHex: "6B1F2A", secondaryHex: "B3A369", youtubeChannel: "https://www.youtube.com/@universityofprovidenceargo2651")
    static let dickinsonState = School(id: "dsu", name: "Dickinson State", nickname: "Blue Hawks", abbreviation: "DSU", colorHex: "003A70", secondaryHex: "9EA2A2", youtubeChannel: "https://www.youtube.com/@bluehawksportsnetwork")
    static let dakotaState = School(id: "dakst", name: "Dakota State", nickname: "Trojans", abbreviation: "DAKST", colorHex: "00447C", secondaryHex: "F2B01E", youtubeChannel: nil)
    static let mayvilleState = School(id: "msu", name: "Mayville State", nickname: "Comets", abbreviation: "MAYV", colorHex: "003057", secondaryHex: "E5484D", youtubeChannel: nil)
    static let valleyCity = School(id: "vcsu", name: "Valley City State", nickname: "Vikings", abbreviation: "VCSU", colorHex: "8A1538", secondaryHex: "9EA2A2", youtubeChannel: nil)
    static let bellevue = School(id: "bell", name: "Bellevue", nickname: "Bruins", abbreviation: "BELL", colorHex: "46166B", secondaryHex: "9EA2A2", youtubeChannel: "https://www.youtube.com/@BellevueBruins/streams")
    static let bismarckState = School(id: "bsc", name: "Bismarck State", nickname: "Mystics", abbreviation: "BSC", colorHex: "F4633A", secondaryHex: "0B1220", youtubeChannel: nil)

    static let southernOregon = School(id: "sou", name: "Southern Oregon", nickname: "Raiders", abbreviation: "SOU", colorHex: "9D2235", secondaryHex: "0B1220", youtubeChannel: nil)
    static let arizonaChristian = School(id: "acu", name: "Arizona Christian", nickname: "Firestorm", abbreviation: "ACU", colorHex: "8B0E04", secondaryHex: "F2B01E", youtubeChannel: nil)
    static let simpson = School(id: "simpson", name: "Simpson", nickname: "Red Hawks", abbreviation: "SIMP", colorHex: "A6192E", secondaryHex: "0B1220", youtubeChannel: nil)

    // 12 full members play every Frontier sport. The 5 affiliates (Arizona
    // Christian, College of Idaho, Eastern Oregon, Simpson, Southern Oregon)
    // play Frontier football only, so they never appear in basketball games
    // or standings. Source: the conference calendar feed (fcsports.org).
    static let footballAffiliateIDs: Set<String> = ["acu", "cofi", "eou", "simpson", "sou"]

    static let schools: [School] = [
        arizonaChristian, bellevue, bismarckState, carroll, collegeOfIdaho,
        dakotaState, dickinsonState, easternOregon, mayvilleState, montanaTech,
        montanaWestern, msuNorthern, providence, rockyMountain, simpson,
        southernOregon, valleyCity,
    ]

    // MARK: Dates (relative to "now" so the demo always looks alive)

    private static func at(dayOffset: Int, hour: Int, minute: Int = 0) -> Date {
        let cal = Calendar.current
        let base = cal.date(byAdding: .day, value: dayOffset, to: cal.startOfDay(for: Date()))!
        return cal.date(bySettingHour: hour, minute: minute, second: 0, of: base)!
    }

    // MARK: Games

    static let liveGame = Game(
        id: "live-mbb-mtech-carroll",
        sport: .mensBasketball,
        home: GameTeamSide(school: montanaTech, score: 54, record: "7-1", rank: 6),
        away: GameTeamSide(school: carroll, score: 49, record: "6-2", rank: 14),
        date: at(dayOffset: 0, hour: max(Calendar.current.component(.hour, from: Date()) - 1, 0)),
        status: .live,
        period: "2nd Half · 12:48",
        venue: "Kelvin Sampson Court, Butte",
        videoURL: URL(string: "https://www.youtube.com/@MontanaTechAthletics/streams"),
        statsURL: URL(string: "https://naiastats.prestosports.com/sports/mbkb/2026-27/boxscores/20261203_18a5.xml")
    )

    static let liveGame2 = Game(
        id: "live-wbb-prov-rocky",
        sport: .womensBasketball,
        home: GameTeamSide(school: rockyMountain, score: 31, record: "5-3"),
        away: GameTeamSide(school: providence, score: 38, record: "8-1", rank: 19),
        date: at(dayOffset: 0, hour: max(Calendar.current.component(.hour, from: Date()) - 1, 0), minute: 30),
        status: .live,
        period: "3rd Quarter · 04:12",
        venue: "Fortin Center, Billings",
        videoURL: URL(string: "https://gobattlinbears.com"),
        statsURL: URL(string: "https://naiastats.prestosports.com/sports/wbkb/2026-27/boxscores/20261203_hdz6.xml")
    )

    static let upcomingGames: [Game] = [
        Game(id: "u1", sport: .mensBasketball,
             home: GameTeamSide(school: bellevue, record: "6-3"),
             away: GameTeamSide(school: bismarckState, record: "4-5"),
             date: at(dayOffset: 1, hour: 18), status: .upcoming,
             venue: "Bruin Arena, Bellevue",
             videoURL: URL(string: "https://www.youtube.com/@BellevueBruins/streams")),
        Game(id: "u2", sport: .womensBasketball,
             home: GameTeamSide(school: dakotaState, record: "7-4"),
             away: GameTeamSide(school: dickinsonState, record: "5-6"),
             date: at(dayOffset: 1, hour: 16), status: .upcoming,
             venue: "DSU Fieldhouse, Madison",
             videoURL: URL(string: "https://www.youtube.com/@bluehawksportsnetwork")),
        Game(id: "u3", sport: .womensBasketball,
             home: GameTeamSide(school: carroll, record: "9-2", rank: 11),
             away: GameTeamSide(school: msuNorthern, record: "2-7"),
             date: at(dayOffset: 1, hour: 17), status: .upcoming,
             venue: "PE Center, Helena",
             videoURL: URL(string: "https://www.youtube.com/@carrollathletics")),
        Game(id: "u4", sport: .football,
             home: GameTeamSide(school: collegeOfIdaho, record: "11-0", rank: 1),
             away: GameTeamSide(school: montanaTech, record: "11-1", rank: 4),
             date: at(dayOffset: 4, hour: 13), status: .upcoming,
             venue: "NAIA Quarterfinal · Simplot Stadium, Caldwell",
             videoURL: URL(string: "https://www.youtube.com/@MontanaTechAthletics/streams"), postseason: "NAIA Football Championship Series"),
        Game(id: "u5", sport: .mensBasketball,
             home: GameTeamSide(school: montanaWestern, record: "4-6"),
             away: GameTeamSide(school: dickinsonState, record: "6-4"),
             date: at(dayOffset: 2, hour: 19), status: .upcoming,
             venue: "Straugh Gymnasium, Dillon"),
        // Indoor track opens: one card per meet, every conference team entered
        meet(id: "m-witrack", sport: .womensIndoorTrack, name: "Mike Thorson Open",
             date: at(dayOffset: 1, hour: 12), status: .upcoming,
             entries: [MeetEntry(school: valleyCity), MeetEntry(school: mayvilleState), MeetEntry(school: dickinsonState)]),
        meet(id: "m-mitrack", sport: .mensIndoorTrack, name: "Mike Thorson Open",
             date: at(dayOffset: 1, hour: 12), status: .upcoming,
             entries: [MeetEntry(school: valleyCity), MeetEntry(school: mayvilleState), MeetEntry(school: dickinsonState)]),
    ]

    /// A sample meet: an all-day card with the conference teams entered.
    static func meet(id: String, sport: Sport, name: String, date: Date, status: GameStatus,
                     entries: [MeetEntry], venue: String? = nil, postseason: String? = nil) -> Game {
        let host = School(id: "meet-\(id)", name: name, nickname: "", abbreviation: FeedMapper.abbreviation(for: name),
                          colorHex: "3D4759", secondaryHex: "9EA2A2", youtubeChannel: nil)
        return Game(id: id, sport: sport, home: GameTeamSide(school: entries[0].school), away: GameTeamSide(school: host),
                    date: date, status: status, period: status == .finished ? "Final" : nil, venue: venue,
                    videoURL: nil, hlsURL: nil, statsURL: nil, isConference: false, postseason: postseason,
                    meet: name, entries: entries, allDay: true)
    }

    static let finishedGames: [Game] = [
        // Women's half of tonight's Carroll at Montana Tech doubleheader
        Game(id: "dh-wbb-mtech-carroll", sport: .womensBasketball,
             home: GameTeamSide(school: montanaTech, score: 63, record: "8-2", rank: 6),
             away: GameTeamSide(school: carroll, score: 70, record: "10-2", rank: 11),
             date: at(dayOffset: 0, hour: max(Calendar.current.component(.hour, from: Date()) - 3, 0)),
             status: .finished, period: "Final",
             venue: "Kelvin Sampson Court, Butte",
             videoURL: URL(string: "https://www.youtube.com/@MontanaTechAthletics/streams")),
        Game(id: "f1", sport: .football,
             home: GameTeamSide(school: montanaTech, score: 28, record: "11-1", rank: 4),
             away: GameTeamSide(school: easternOregon, score: 0, record: "9-3", rank: 17),
             date: at(dayOffset: -3, hour: 13), status: .finished, period: "Final",
             venue: "NAIA Second Round · Butte",
             videoURL: URL(string: "https://www.youtube.com/@MontanaTechAthletics/streams"), postseason: "NAIA Football Championship Series"),
        Game(id: "f2", sport: .football,
             home: GameTeamSide(school: collegeOfIdaho, score: 49, record: "11-0", rank: 1),
             away: GameTeamSide(school: valleyCity, score: 7, record: "8-3"),
             date: at(dayOffset: -3, hour: 12), status: .finished, period: "Final",
             venue: "NAIA Second Round · Caldwell", postseason: "NAIA Football Championship Series"),
        Game(id: "f3", sport: .mensBasketball,
             home: GameTeamSide(school: mayvilleState, score: 82, record: "7-4"),
             away: GameTeamSide(school: valleyCity, score: 61, record: "2-8"),
             date: at(dayOffset: -2, hour: 19), status: .finished, period: "Final",
             venue: "Comet Fieldhouse, Mayville"),
        Game(id: "f4", sport: .womensBasketball,
             home: GameTeamSide(school: montanaTech, score: 74, record: "8-1", rank: 6),
             away: GameTeamSide(school: montanaWestern, score: 58, record: "4-6"),
             date: at(dayOffset: -1, hour: 18), status: .finished, period: "Final",
             venue: "Kelvin Sampson Court, Butte",
             videoURL: URL(string: "https://www.youtube.com/@MontanaTechAthletics/streams")),
        Game(id: "f5", sport: .volleyball,
             home: GameTeamSide(school: carroll, score: 3, record: "26-6"),
             away: GameTeamSide(school: providence, score: 1, record: "22-9"),
             date: at(dayOffset: -4, hour: 19), status: .finished, period: "Final",
             venue: "PE Center, Helena",
             videoURL: URL(string: "https://www.youtube.com/@carrollathletics")),
    ]

    static var allGames: [Game] { [liveGame, liveGame2] + upcomingGames + finishedGames }

    // MARK: News

    static let news: [NewsItem] = [
        NewsItem(id: "n1",
                 headline: "2026-27 Erck Hotels/Frontier Conference Men's Basketball Players of the Week – No. 6 Edition Announced",
                 sport: .mensBasketball, date: at(dayOffset: -1, hour: 9),
                 summary: "Weekly honors go to Rocky Mountain's Kuon Kuon on defense and Mayville State's leading scorer on offense after a two-win week.",
                 link: URL(string: "https://fcsports.org/news/2026/11/30/2026-27-erck-hotels-frontier-conference-mens-basketball-players-of-the-week-no-6-edition-announced.aspx")),
        NewsItem(id: "n2",
                 headline: "Montana Tech Sweeps Sixth Edition of Women's Basketball Weekly Honors",
                 sport: .womensBasketball, date: at(dayOffset: -1, hour: 8),
                 summary: "Oredigger standouts claim both offensive and defensive player of the week after an unbeaten stretch at home.",
                 link: URL(string: "https://fcsports.org/news/2026/11/30/montana-tech-sweeps-sixth-edition-of-2026-27-erck-hotels-frontier-conference-womens-basketball-weekly-honors.aspx")),
        NewsItem(id: "n3",
                 headline: "College of Idaho, Montana Tech Advance to NAIA Football Championship Series Quarterfinals",
                 sport: .football, date: at(dayOffset: -3, hour: 20),
                 summary: "The Yotes rolled with 49 unanswered points while the Orediggers blanked No. 17 Eastern Oregon 28-0 in Butte.",
                 link: URL(string: "https://fcsports.org/news/2026/11/29/college-of-idaho-montana-tech-advance-to-naia-football-championship-series-quarterfinals.aspx")),
        NewsItem(id: "n4",
                 headline: "No. 4 Montana Tech Shuts Out No. 17 Eastern Oregon, Advances to NAIA Quarterfinals",
                 sport: .football, date: at(dayOffset: -3, hour: 18),
                 summary: "A dominant defensive effort sends the Orediggers to the quarterfinals for the second straight season.",
                 link: URL(string: "https://fcsports.org/news/2026/11/28/no-4-montana-tech-shuts-out-no-17-eastern-oregon.aspx")),
        NewsItem(id: "n5",
                 headline: "Football's Kautzman Named Mitchell Award Semifinalist",
                 sport: .football, date: at(dayOffset: -5, hour: 10),
                 summary: "The senior quarterback is among 12 national semifinalists for the NAIA's top player honor."),
        NewsItem(id: "n6",
                 headline: "ACU Shows Out With 47 NAIA Scholar Athletes",
                 sport: nil, date: at(dayOffset: -6, hour: 12),
                 summary: "Arizona Christian leads the conference in fall scholar-athlete honorees."),
    ]

    // MARK: Standings

    static let footballStandings = StandingsTable(
        sport: .football, season: "2026",
        rows: [
            StandingRow(school: montanaTech, division: "East", conferenceRecord: "6-0", overallRecord: "11-1", rank: 4, clinched: true),
            StandingRow(school: rockyMountain, division: "East", conferenceRecord: "4-2", overallRecord: "5-5"),
            StandingRow(school: dickinsonState, division: "East", conferenceRecord: "4-2", overallRecord: "5-6"),
            StandingRow(school: dakotaState, division: "East", conferenceRecord: "3-3", overallRecord: "7-4"),
            StandingRow(school: mayvilleState, division: "East", conferenceRecord: "3-3", overallRecord: "7-4"),
            StandingRow(school: valleyCity, division: "East", conferenceRecord: "3-3", overallRecord: "8-3"),
            StandingRow(school: msuNorthern, division: "East", conferenceRecord: "0-6", overallRecord: "0-11"),
            StandingRow(school: collegeOfIdaho, division: "West", conferenceRecord: "6-0", overallRecord: "11-0", rank: 1, clinched: true),
            StandingRow(school: easternOregon, division: "West", conferenceRecord: "5-1", overallRecord: "9-3", rank: 17),
            StandingRow(school: carroll, division: "West", conferenceRecord: "4-2", overallRecord: "7-3", rank: 14),
            StandingRow(school: southernOregon, division: "West", conferenceRecord: "3-3", overallRecord: "6-5"),
            StandingRow(school: arizonaChristian, division: "West", conferenceRecord: "2-4", overallRecord: "4-7"),
            StandingRow(school: montanaWestern, division: "West", conferenceRecord: "1-5", overallRecord: "3-7"),
            StandingRow(school: simpson, division: "West", conferenceRecord: "0-6", overallRecord: "1-10"),
        ]
    )

    static let mbbStandings = StandingsTable(
        sport: .mensBasketball, season: "2026-27",
        rows: [
            StandingRow(school: montanaTech, division: "", conferenceRecord: "4-0", overallRecord: "7-1", rank: 6),
            StandingRow(school: carroll, division: "", conferenceRecord: "3-1", overallRecord: "6-2", rank: 14),
            StandingRow(school: dickinsonState, division: "", conferenceRecord: "3-1", overallRecord: "6-4"),
            StandingRow(school: mayvilleState, division: "", conferenceRecord: "2-2", overallRecord: "7-4"),
            StandingRow(school: bellevue, division: "", conferenceRecord: "2-2", overallRecord: "6-3"),
            StandingRow(school: providence, division: "", conferenceRecord: "2-2", overallRecord: "5-4"),
            StandingRow(school: dakotaState, division: "", conferenceRecord: "2-2", overallRecord: "6-5"),
            StandingRow(school: rockyMountain, division: "", conferenceRecord: "1-3", overallRecord: "4-5"),
            StandingRow(school: montanaWestern, division: "", conferenceRecord: "1-3", overallRecord: "4-6"),
            StandingRow(school: msuNorthern, division: "", conferenceRecord: "1-3", overallRecord: "3-5"),
            StandingRow(school: bismarckState, division: "", conferenceRecord: "1-3", overallRecord: "4-5"),
            StandingRow(school: valleyCity, division: "", conferenceRecord: "0-4", overallRecord: "2-8"),
        ]
    )

    static let wbbStandings = StandingsTable(
        sport: .womensBasketball, season: "2026-27",
        rows: [
            StandingRow(school: providence, division: "", conferenceRecord: "4-0", overallRecord: "8-1", rank: 19),
            StandingRow(school: montanaTech, division: "", conferenceRecord: "3-1", overallRecord: "8-1", rank: 6),
            StandingRow(school: carroll, division: "", conferenceRecord: "3-1", overallRecord: "9-2", rank: 11),
            StandingRow(school: dakotaState, division: "", conferenceRecord: "2-2", overallRecord: "7-4"),
            StandingRow(school: bellevue, division: "", conferenceRecord: "2-2", overallRecord: "6-4"),
            StandingRow(school: dickinsonState, division: "", conferenceRecord: "2-2", overallRecord: "5-6"),
            StandingRow(school: mayvilleState, division: "", conferenceRecord: "2-2", overallRecord: "5-5"),
            StandingRow(school: rockyMountain, division: "", conferenceRecord: "1-3", overallRecord: "5-3"),
            StandingRow(school: bismarckState, division: "", conferenceRecord: "1-3", overallRecord: "4-6"),
            StandingRow(school: valleyCity, division: "", conferenceRecord: "1-3", overallRecord: "3-7"),
            StandingRow(school: msuNorthern, division: "", conferenceRecord: "1-3", overallRecord: "2-7"),
            StandingRow(school: montanaWestern, division: "", conferenceRecord: "0-4", overallRecord: "4-6"),
        ]
    )

    static let vbStandings = StandingsTable(
        sport: .volleyball, season: "2026",
        rows: [
            StandingRow(school: carroll, division: "", conferenceRecord: "20-2", overallRecord: "26-6", clinched: true),
            StandingRow(school: providence, division: "", conferenceRecord: "18-4", overallRecord: "22-9"),
            StandingRow(school: dickinsonState, division: "", conferenceRecord: "16-6", overallRecord: "21-10"),
            StandingRow(school: bellevue, division: "", conferenceRecord: "15-7", overallRecord: "20-11"),
            StandingRow(school: dakotaState, division: "", conferenceRecord: "13-9", overallRecord: "17-14"),
            StandingRow(school: mayvilleState, division: "", conferenceRecord: "12-10", overallRecord: "15-15"),
            StandingRow(school: rockyMountain, division: "", conferenceRecord: "10-12", overallRecord: "13-17"),
            StandingRow(school: montanaTech, division: "", conferenceRecord: "9-13", overallRecord: "12-18"),
            StandingRow(school: valleyCity, division: "", conferenceRecord: "7-15", overallRecord: "9-21"),
            StandingRow(school: bismarckState, division: "", conferenceRecord: "5-17", overallRecord: "8-22"),
            StandingRow(school: montanaWestern, division: "", conferenceRecord: "4-18", overallRecord: "6-24"),
            StandingRow(school: msuNorthern, division: "", conferenceRecord: "3-19", overallRecord: "4-26"),
        ]
    )

    static let standings: [StandingsTable] = [footballStandings, mbbStandings, wbbStandings, vbStandings]

    // MARK: Live stats (demo box score for the featured game)

    static let liveStats: [StatLine] = [
        StatLine(label: "Field Goals", away: "19-41 (46%)", home: "21-44 (48%)"),
        StatLine(label: "3-Pointers", away: "6-17", home: "7-19"),
        StatLine(label: "Free Throws", away: "5-7", home: "5-6"),
        StatLine(label: "Rebounds", away: "22", home: "26"),
        StatLine(label: "Assists", away: "11", home: "14"),
        StatLine(label: "Turnovers", away: "9", home: "7"),
        StatLine(label: "Largest Lead", away: "8", home: "7"),
    ]
}
