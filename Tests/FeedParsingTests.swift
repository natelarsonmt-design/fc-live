import XCTest
@testable import FCLive

/// Parses real captured responses from fcsports.org (Tests/Fixtures/),
/// so CI proves the live-data pipeline against the actual feed shapes.
final class FeedParsingTests: XCTestCase {

    // Fixture window: games from 2026-11-25 through 2026-12-15.
    private let fixtureNow = ISO8601DateFormatter().date(from: "2026-12-01T20:00:00Z")!

    private func fixture(_ name: String, _ ext: String) throws -> Data {
        let bundle = Bundle(for: FeedParsingTests.self)
        let url = try XCTUnwrap(bundle.url(forResource: name, withExtension: ext),
                                "missing fixture \(name).\(ext)")
        return try Data(contentsOf: url)
    }

    private func loadFeed() throws -> [FeedGame] {
        try JSONDecoder().decode([FeedGame].self, from: fixture("calendar-allsports", "json"))
    }

    // MARK: Calendar JSON

    func testCalendarFixtureDecodes() throws {
        let feed = try loadFeed()
        XCTAssertGreaterThan(feed.count, 40)
        XCTAssertTrue(feed.contains { $0.sport?.shortname == "mbball" })
        XCTAssertTrue(feed.contains { $0.sport?.shortname == "wbball" })
    }

    func testMappingDeduplicatesConferencePairs() throws {
        let mapped = FeedMapper.mapCatalog(try loadFeed(), base: SampleData.schools, now: fixtureNow)
        XCTAssertFalse(mapped.games.isEmpty)

        var keys = Set<String>()
        for game in mapped.games {
            let pair = [game.home.school.id, game.away.school.id].sorted().joined(separator: "+")
            let key = "\(game.sport.rawValue)|\(Int(game.date.timeIntervalSince1970))|\(pair)"
            XCTAssertTrue(keys.insert(key).inserted, "duplicate matchup: \(game.longTitle)")
        }
    }

    func testKnownFinalScoresAndOrientation() throws {
        let mapped = FeedMapper.mapCatalog(try loadFeed(), base: SampleData.schools, now: fixtureNow)

        // Valley City State at Mayville State (MBB, Nov 25): Mayville won 82-61 at home.
        let mayville = try XCTUnwrap(mapped.games.first {
            $0.sport == .mensBasketball && $0.home.school.id == "msu" && $0.away.school.id == "vcsu"
        })
        XCTAssertEqual(mayville.status, .finished)
        XCTAssertEqual(mayville.home.score, 82)
        XCTAssertEqual(mayville.away.score, 61)
        XCTAssertTrue(mayville.isConference)

        // Montana Tech at Montana Western (MBB, Nov 27): Western lost 71-99 at home.
        let western = try XCTUnwrap(mapped.games.first {
            $0.sport == .mensBasketball && $0.home.school.id == "umw" && $0.away.school.id == "mtech"
        })
        XCTAssertEqual(western.home.score, 71)
        XCTAssertEqual(western.away.score, 99)
    }

    func testUpcomingGamesHaveNoScores() throws {
        let mapped = FeedMapper.mapCatalog(try loadFeed(), base: SampleData.schools, now: fixtureNow)
        let upcoming = mapped.games.filter { $0.status == .upcoming }
        XCTAssertFalse(upcoming.isEmpty)
        for game in upcoming {
            XCTAssertNil(game.home.score, game.longTitle)
            XCTAssertNil(game.away.score, game.longTitle)
            XCTAssertGreaterThan(game.date, fixtureNow)
        }
    }

    func testSchoolsEnrichedWithColorsAndLogos() throws {
        let mapped = FeedMapper.mapCatalog(try loadFeed(), base: SampleData.schools, now: fixtureNow)
        let tech = try XCTUnwrap(mapped.schools.first { $0.id == "mtech" })
        XCTAssertEqual(tech.colorHex.lowercased(), "215530")  // live feed color
        XCTAssertNotNil(tech.logoURL)
        XCTAssertTrue(mapped.schools.count >= SampleData.schools.count)
    }

    func testVideoAndStatsLinksSurvive() throws {
        let mapped = FeedMapper.mapCatalog(try loadFeed(), base: SampleData.schools, now: fixtureNow)
        XCTAssertTrue(mapped.games.contains { $0.videoURL != nil }, "no video links mapped")
        XCTAssertTrue(mapped.games.contains { $0.statsURL != nil }, "no stats links mapped")
        XCTAssertTrue(
            mapped.games.contains { $0.status == .finished && $0.statsURL?.path.contains("boxscore") == true },
            "no box-score links on finished games"
        )
    }

    // MARK: Standings HTML

    func testStandingsParserReadsRealTable() throws {
        let html = String(decoding: try fixture("standings-mbball", "html"), as: UTF8.self)
        let table = try XCTUnwrap(StandingsParser.parse(html: html, sport: .mensBasketball,
                                                        schools: SampleData.schools))
        XCTAssertEqual(table.season, "2026-27")
        XCTAssertGreaterThanOrEqual(table.rows.count, 8)

        let tech = try XCTUnwrap(table.rows.first { $0.school.id == "mtech" })
        XCTAssertEqual(tech.conferenceRecord, "1-0")
        XCTAssertEqual(tech.overallRecord, "7-0")
        XCTAssertEqual(tech.rank, 6)
    }

    // MARK: Box score HTML

    private func loadBoxScore() throws -> BoxScore {
        let html = String(decoding: try fixture("boxscore-wbball", "html"), as: UTF8.self)
        return try XCTUnwrap(BoxscoreParser.parse(html: html))
    }

    func testBoxScoreTeamTotals() throws {
        let box = try loadBoxScore()
        XCTAssertEqual(box.teams.map(\.name), ["Valley City State", "Mayville State"])

        let vcsu = try XCTUnwrap(box.team(matching: "Valley City State"))
        XCTAssertEqual(vcsu.values["FG"], "25-59")
        XCTAssertEqual(vcsu.values["PTS"], "69")
        XCTAssertNil(vcsu.values["MIN"], "per-player bookkeeping should be filtered")

        let mayville = try XCTUnwrap(box.team(matching: "Mayville State"))
        XCTAssertEqual(mayville.values["REB"], "36")
        XCTAssertEqual(mayville.values["PTS"], "58")
    }

    func testBoxScoreTopScorers() throws {
        let box = try loadBoxScore()
        XCTAssertEqual(box.teams[0].topScorer, "Liz Lukken — 23 PTS, 3 REB")
        XCTAssertTrue(box.teams[1].topScorer?.contains("Misti Zempel") == true)
    }

    func testBoxScoreLineScore() throws {
        let box = try loadBoxScore()
        XCTAssertEqual(box.periodHeaders, ["1", "2", "3", "4"])
        XCTAssertEqual(box.lineRows.count, 2)
        XCTAssertEqual(box.lineRows[0].name, "Valley City State")
        XCTAssertEqual(box.lineRows[0].periods, ["9", "23", "16", "21"])
        XCTAssertEqual(box.lineRows[0].total, "69")
        XCTAssertEqual(box.lineRows[1].total, "58")
    }

    func testBoxScoreStatLines() throws {
        let box = try loadBoxScore()
        let lines = box.statLines(awayName: "Valley City State", homeName: "Mayville State")
        XCTAssertFalse(lines.isEmpty)
        let points = try XCTUnwrap(lines.first { $0.label == "Points" })
        XCTAssertEqual(points.away, "69")
        XCTAssertEqual(points.home, "58")
        let rebounds = try XCTUnwrap(lines.first { $0.label == "Rebounds" })
        XCTAssertEqual(rebounds.away, "28")
        XCTAssertEqual(rebounds.home, "36")
    }

    // MARK: Stream map

    func testStreamMapAppliesSchoolAndGameOverrides() throws {
        let json = """
        {
          "_readme": "ignored",
          "schools": { "mtech": "https://stream.example.com/tech/master.m3u8" },
          "games": { "fc-2": "https://stream.example.com/special.m3u8" }
        }
        """
        let map = try JSONDecoder().decode(StreamMap.self, from: Data(json.utf8))

        let tech = SampleData.montanaTech
        let carroll = SampleData.carroll
        func game(_ id: String, home: School, away: School) -> Game {
            Game(id: id, sport: .mensBasketball,
                 home: GameTeamSide(school: home, score: nil, record: nil, rank: nil),
                 away: GameTeamSide(school: away, score: nil, record: nil, rank: nil),
                 date: fixtureNow, status: .live, period: nil, venue: nil,
                 videoURL: nil, hlsURL: nil, statsURL: nil, isConference: true)
        }

        let games = map.apply(to: [
            game("fc-1", home: tech, away: carroll),      // school match (home = mtech)
            game("fc-2", home: carroll, away: tech),      // game override
            game("fc-3", home: carroll, away: tech),      // no match
        ])

        XCTAssertEqual(games[0].hlsURL?.absoluteString, "https://stream.example.com/tech/master.m3u8")
        XCTAssertEqual(games[1].hlsURL?.absoluteString, "https://stream.example.com/special.m3u8")
        XCTAssertNil(games[2].hlsURL)
        XCTAssertTrue(games[0].isWatchable)
    }

    // MARK: News RSS

    func testNewsRSSParses() throws {
        let items = RSSParser.parse(data: try fixture("news", "rss"))
        XCTAssertFalse(items.isEmpty)
        for item in items {
            XCTAssertFalse(item.headline.isEmpty)
        }
        XCTAssertTrue(items.contains { $0.link?.scheme?.hasPrefix("http") == true })
    }
}
