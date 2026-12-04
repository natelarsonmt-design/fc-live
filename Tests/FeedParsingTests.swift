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

    func testBoxScorePlayers() throws {
        let box = try loadBoxScore()
        let vcsu = try XCTUnwrap(box.team(matching: "Valley City State"))
        // 13 players (the "TM Team" row isn't one), starters first.
        XCTAssertEqual(vcsu.players.count, 13)
        XCTAssertEqual(vcsu.players.filter(\.starter).count, 5)
        let liz = try XCTUnwrap(vcsu.players.first)
        XCTAssertEqual(liz.number, "11")
        XCTAssertEqual(liz.name, "Liz Lukken")
        XCTAssertEqual(liz.values["PTS"], "23")
        XCTAssertEqual(liz.values["MIN"], "34")
        XCTAssertEqual(liz.values["FG"], "7-11")
        XCTAssertFalse(vcsu.players.contains { $0.name == "Team" })
        XCTAssertEqual(Array(vcsu.playerColumns.prefix(7)), ["MIN", "PTS", "REB", "A", "FG", "3PT", "FT"])
        XCTAssertFalse(vcsu.playerLabels.contains("GS"))
        XCTAssertFalse(try XCTUnwrap(box.team(matching: "Mayville State")).players.isEmpty)
    }

    func testBoxScorePairsTeamsByPageOrderWhenNamesDiffer() throws {
        let box = try loadBoxScore()
        // Schedule names the page doesn't use: visitor first, as printed.
        let pair = try XCTUnwrap(box.pair(awayName: "VCSU", homeName: "MSU"))
        XCTAssertEqual(pair.away.name, "Valley City State")
        XCTAssertEqual(pair.home.name, "Mayville State")
        // One name matches the home side: the other team is the visitor.
        let flipped = try XCTUnwrap(box.pair(awayName: "Vikings", homeName: "Valley City State"))
        XCTAssertEqual(flipped.away.name, "Mayville State")
        XCTAssertEqual(flipped.home.name, "Valley City State")
        XCTAssertEqual(box.statLines(awayName: "VCSU", homeName: "MSU").first { $0.label == "Points" }?.away, "69")
    }

    func testParsesPrestoSportsBoxScore() throws {
        let html = String(decoding: try fixture("presto-boxscore-mbkb", "html"), as: UTF8.self)
        let box = try XCTUnwrap(BoxscoreParser.parse(html: html))
        XCTAssertEqual(box.periodHeaders, ["1", "2"])
        XCTAssertEqual(box.lineRows.map(\.name), ["Lawrence Tech", "Cleary (MI)"])
        XCTAssertEqual(box.lineRows[0].periods, ["45", "40"])
        XCTAssertEqual(box.lineRows[1].total, "68")

        // Each team once, though the page prints every table twice.
        XCTAssertEqual(box.teams.map(\.name), ["Lawrence Tech", "Cleary (MI)"])
        let ltu = box.teams[0]
        XCTAssertEqual(ltu.players.count, 12)
        XCTAssertEqual(ltu.players.filter(\.starter).count, 5)
        XCTAssertEqual(box.teams[1].players.count, 13)
        let lake = ltu.players[0]
        XCTAssertEqual(lake.number, "3")
        XCTAssertEqual(lake.name, "Lake McIntosh")
        XCTAssertTrue(lake.starter)
        XCTAssertEqual(lake.values["FG"], "2-11")
        XCTAssertEqual(lake.values["ORB-DRB"], "1-7")
        XCTAssertEqual(lake.values["A"], "6")
        XCTAssertEqual(lake.values["PTS"], "5")
        XCTAssertFalse(ltu.players.contains { $0.name == "Team" })
        XCTAssertFalse(try XCTUnwrap(ltu.players.last).starter)
        // Same columns as a SIDEARM box score.
        XCTAssertEqual(Array(ltu.playerColumns.prefix(8)), ["MIN", "PTS", "REB", "A", "FG", "3PT", "FT", "ORB-DRB"])
        XCTAssertEqual(ltu.topScorer, "Vuk Zarubica — 27 PTS, 8 REB")

        // Team tab from the totals rows.
        XCTAssertEqual(ltu.values["FG"], "36-71")
        XCTAssertNil(ltu.values["MIN"])
        let lines = box.statLines(awayName: "Lawrence Tech University", homeName: "Cleary")
        XCTAssertEqual(Array(lines.prefix(6).map(\.label)),
                       ["Field Goals", "3-Pointers", "Free Throws", "Off-Def Rebounds", "Rebounds", "Assists"])
        XCTAssertEqual(lines.first { $0.label == "Points" }?.away, "85")
        XCTAssertEqual(lines.first { $0.label == "Points" }?.home, "68")
    }

    private func prestoBox(_ sport: String) throws -> BoxScore {
        let html = String(decoding: try fixture("presto-boxscore-\(sport)", "html"), as: UTF8.self)
        return try XCTUnwrap(BoxscoreParser.parse(html: html))
    }

    func testParsesPrestoFootballBoxScore() throws {
        let box = try prestoBox("fball")
        XCTAssertEqual(box.periodHeaders, ["1", "2", "3", "4"])
        XCTAssertEqual(box.lineRows.map(\.name), ["Dordt (IA)", "Northwestern"])
        XCTAssertEqual(box.lineRows[0].total, "66")
        let dordt = box.teams[0]
        XCTAssertEqual(dordt.playerGroups.map(\.title), ["Passing", "Rushing", "Receiving", "Kicking", "Punting", "Kickoffs",
                                                         "Kickoff Returns", "Punt Returns", "Interception Returns", "Defense"])
        let passing = dordt.playerGroups[0]
        XCTAssertEqual(passing.columns, ["C-A", "YDS", "LG", "TD", "INT"])
        XCTAssertEqual(passing.players[0].name, "Noah Strickfaden")
        XCTAssertEqual(passing.players[0].values["C-A"], "13-21")
        XCTAssertEqual(passing.players[0].values["YDS"], "198")
        // The defense table names each team in a header row inside one table.
        let defense = try XCTUnwrap(dordt.playerGroups.last)
        XCTAssertEqual(defense.players.count, 33)
        XCTAssertEqual(defense.players[0].number, "E3")
        XCTAssertEqual(defense.totals["Total"], "80")
        XCTAssertEqual(box.teams[1].playerGroups.first { $0.title == "Defense" }?.players.count, 16)
        XCTAssertEqual(box.teams[1].playerGroups.first { $0.title == "Fumbles" }?.labels, ["NO", "LOST"])
        // Team tab from the page's team statistics table.
        let lines = box.statLines(awayName: "Dordt", homeName: "Northwestern")
        XCTAssertEqual(lines.first, StatLine(label: "First Downs", away: "20", home: "25"))
        XCTAssertEqual(lines.first { $0.label == "Time of Possession" }?.home, "37:10")
    }

    func testParsesPrestoVolleyballBoxScore() throws {
        let box = try prestoBox("wvball")
        XCTAssertEqual(box.periodHeaders, ["1", "2", "3", "4", "5"])
        XCTAssertEqual(box.lineRows[0].total, "3")
        XCTAssertEqual(box.teams[0].playerGroups.count, 1)
        let nwc = box.teams[0].playerGroups[0]
        XCTAssertEqual(nwc.title, "Players")
        XCTAssertEqual(nwc.players.count, 11)
        XCTAssertEqual(nwc.players[0].number, "01")
        XCTAssertEqual(nwc.players[0].name, "Madi Nemmers")
        XCTAssertTrue(nwc.players[0].starter)
        XCTAssertEqual(nwc.players[1].values["A"], "56")
        XCTAssertEqual(nwc.totals["K"], "68")
        XCTAssertEqual(box.statLines(awayName: "Northwestern", homeName: "Dordt").first,
                       StatLine(label: "Kills", away: "68", home: "56"))
    }

    func testParsesPrestoSoccerBoxScore() throws {
        let box = try prestoBox("msoc")
        XCTAssertEqual(box.teams[0].playerGroups.map(\.title), ["Players", "Goalkeeping"])
        XCTAssertEqual(box.teams[0].playerGroups[0].players.count, 18)
        let keeper = try XCTUnwrap(box.teams[0].playerGroups[1].players.first)
        XCTAssertEqual(keeper.name, "Edoardo Alessandrini (L, 10-4-3)")
        XCTAssertEqual(keeper.values["SV"], "7")
        XCTAssertEqual(box.statLines(awayName: "Northwestern", homeName: "Dordt"), [
            StatLine(label: "Shots", away: "8", home: "12"), StatLine(label: "Saves", away: "8", home: "6"),
            StatLine(label: "Corner Kicks", away: "3", home: "2"), StatLine(label: "Fouls", away: "11", home: "8"),
        ])
    }

    func testParsesPrestoBaseballBoxScore() throws {
        let box = try prestoBox("bsb")
        XCTAssertEqual(box.periodHeaders, (1...9).map(String.init))
        XCTAssertEqual(box.lineRows[0].total, "11")
        let doane = box.teams[0]
        XCTAssertEqual(doane.playerGroups.map(\.title), ["Batting", "Pitching"])
        let roth = doane.playerGroups[0].players[0]
        XCTAssertEqual(roth.number, "2b")
        XCTAssertEqual(roth.name, "Carter Roth")
        XCTAssertEqual(roth.values["H"], "2")
        XCTAssertEqual(doane.playerGroups[1].players[0].name, "Gabe Rodriguez (W, 8-1)")
        XCTAssertEqual(doane.playerGroups[1].players[0].values["IP"], "5.1")
        XCTAssertEqual(box.teams[1].playerGroups[0].players.count, 20)
        // Batting totals, then the line score's errors.
        let lines = box.statLines(awayName: "Doane", homeName: "Briar Cliff")
        XCTAssertEqual(lines.first, StatLine(label: "At Bats", away: "37", home: "33"))
        XCTAssertEqual(lines.first { $0.label == "Hits" }, StatLine(label: "Hits", away: "11", home: "9"))
        XCTAssertEqual(lines.last, StatLine(label: "Errors", away: "2", home: "1"))
    }

    func testLiveStatsCarryOtherSportsPlayerGroups() throws {
        let json = """
        {"Pitching":{"Title":"Pitching","Key":{"Uni":"Uni","Name":"Name","IP":"IP"},"Values":[{"Uni":"21","Name":"Ann Lee","IP":"7.0"}]},
         "Players":{"Title":"Batting","Key":{"Uni":"Uni","Name":"Name","AB":"AB","H":"H"},
           "Values":[{"Uni":"7","Name":"JANE DOE","AB":"4","H":"2"},{"Uni":"","Name":"Team","AB":"30","H":"9"}]}}
        """
        let groups = try JSONDecoder().decode(LenientDictionary<SidearmTeamStats.PlayerGroup>.self, from: Data(json.utf8))
        let parsed = LiveStatsParser.playerGroups(groups, order: LiveStatsParser.feedOrder(json))
        XCTAssertEqual(parsed.map(\.title), ["Batting", "Pitching"])
        XCTAssertEqual(parsed[0].labels, ["AB", "H"])
        XCTAssertEqual(parsed[0].players.map(\.name), ["Jane Doe"])
        XCTAssertEqual(parsed[0].players.first?.values["H"], "2")
    }

    func testBoxScoreLinkSkipsChallengedHostsAndPicksBoxScores() {
        func game(_ stats: String?, _ live: String?) -> Game {
            var g = rockyGame(home: SampleData.carroll, away: SampleData.montanaTech)
            g.statsURL = stats.flatMap(URL.init(string:))
            g.liveStatsURL = live.flatMap(URL.init(string:))
            return g
        }
        let whac = "https://whac.net/sports/mbkb/2026-27/boxscores/20261121_1tas.xml"
        let naia = "http://naiastats.prestosports.com/sports/wbkb/2026-27/boxscores/20261203_jzlk.xml"
        XCTAssertEqual(FCSportsAPI.boxScoreURL(for: game(nil, whac))?.absoluteString, whac)
        XCTAssertEqual(FCSportsAPI.boxScoreURL(for: game("https://frontier.fcsports.org/boxscore.aspx?id=1", naia))?.absoluteString,
                       "https://frontier.fcsports.org/boxscore.aspx?id=1")
        XCTAssertNil(FCSportsAPI.boxScoreURL(for: game(nil, naia)))
        XCTAssertNil(FCSportsAPI.boxScoreURL(for: game(nil, "https://gobattlinbears.com/sidearmstats/wbball/summary")))
    }

    func testLiveStatsCarryPlayerLines() throws {
        let live = try loadLive("sidearm-mbball-final")
        let first = try XCTUnwrap(live.home.players.first)
        XCTAssertEqual(first.number, "10")
        XCTAssertEqual(first.name, "M. Jourdan")
        XCTAssertTrue(first.starter)
        XCTAssertEqual(first.values["FG"], "1-6")
        XCTAssertEqual(first.values["PTS"], "2")
        XCTAssertEqual(first.values["ORB-DRB"], "1-5")
        let box = live.boxScore(awayName: "Away", homeName: "Home")
        XCTAssertEqual(box.teams.map(\.name), ["Away", "Home"])
        XCTAssertEqual(Array(box.teams[1].playerColumns.prefix(7)), ["MIN", "PTS", "REB", "A", "FG", "3PT", "FT"])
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

    // MARK: Live stats (SIDEARM Stats game.json)

    private func loadLive(_ name: String) throws -> LiveGameStats {
        try XCTUnwrap(LiveStatsParser.parse(data: try fixture(name, "json")), "\(name) did not parse")
    }

    /// Rocky Mountain vs Georgetown (MBB, Nov 29 2026) — Rocky won 62-56.
    private func rockyGame(home: School, away: School, day: String = "2026-11-29T19:30:00Z") -> Game {
        Game(id: "fc-live", sport: .mensBasketball,
             home: GameTeamSide(school: home, score: nil, record: nil, rank: nil),
             away: GameTeamSide(school: away, score: nil, record: nil, rank: nil),
             date: ISO8601DateFormatter().date(from: day)!, status: .live, period: "In Progress",
             venue: nil, videoURL: nil, hlsURL: nil, statsURL: nil, isConference: false,
             liveStatsURL: URL(string: "https://gobattlinbears.com/sidearmstats/mbball/summary"))
    }

    private let georgetown = School(id: "opp-georgetown", name: "Georgetown", nickname: "",
                                    abbreviation: "GEO", colorHex: "FC681A", secondaryHex: "FFFFFF",
                                    youtubeChannel: nil)

    func testLiveStatsFinalGame() throws {
        let live = try loadLive("sidearm-mbball-final")
        XCTAssertTrue(live.hasStarted)
        XCTAssertTrue(live.isComplete)
        XCTAssertFalse(live.isLive)
        XCTAssertEqual(live.statusText, "Final")
        XCTAssertEqual(live.home.name, "Rocky Mountain College")   // "#14 " rank stripped
        XCTAssertEqual(live.away.name, "Georgetown")
        XCTAssertEqual(live.home.score, 62)
        XCTAssertEqual(live.away.score, 56)
        XCTAssertEqual(live.home.periodScores, ["33", "29"])
        XCTAssertEqual(live.away.periodScores, ["22", "34"])
        XCTAssertEqual(live.periodHeaders, ["1", "2"])
    }

    func testLiveStatsTeamLinesLeadersAndPlays() throws {
        let live = try loadLive("sidearm-mbball-final")

        let fg = try XCTUnwrap(live.statLines.first { $0.label == "Field Goals" })
        XCTAssertEqual(fg.away, "21-48")
        XCTAssertEqual(fg.home, "20-51")
        let reb = try XCTUnwrap(live.statLines.first { $0.label == "Rebounds" })
        XCTAssertEqual(reb.away, "35")
        XCTAssertEqual(reb.home, "29")

        let homePts = try XCTUnwrap(live.home.leaders.first)
        XCTAssertEqual(homePts.category, "Points")
        XCTAssertEqual(homePts.player, "Royce Robinson")
        XCTAssertEqual(homePts.value, "18")
        XCTAssertEqual(live.away.leaders.first?.player, "Rashid Kuta")

        let latest = try XCTUnwrap(live.recentPlays.first)
        XCTAssertTrue(latest.narrative.contains("Mekhi Jourdan"))
        XCTAssertEqual(latest.time, "2nd Half 0:07")
        XCTAssertEqual(latest.isHome, true)
        XCTAssertEqual(live.recentPlays[2].score, "56-62")          // away-home
    }

    func testLiveStatsMatchingAndOrientation() throws {
        let live = try loadLive("sidearm-mbball-final")

        let sameWay = try XCTUnwrap(LiveStatsParser.stats(
            live, matching: rockyGame(home: SampleData.rockyMountain, away: georgetown)))
        XCTAssertEqual(sameWay.home.score, 62)

        // Our schedule has the teams the other way round → stats are flipped to match.
        let flipped = try XCTUnwrap(LiveStatsParser.stats(
            live, matching: rockyGame(home: georgetown, away: SampleData.rockyMountain)))
        XCTAssertEqual(flipped.home.score, 56)
        XCTAssertEqual(flipped.away.score, 62)
        XCTAssertEqual(flipped.recentPlays[2].score, "62-56")
        XCTAssertEqual(flipped.recentPlays.first?.isHome, false)

        // A different day's game must not pick up this (stale) file.
        XCTAssertNil(LiveStatsParser.stats(
            live, matching: rockyGame(home: SampleData.rockyMountain, away: georgetown,
                                      day: "2026-12-05T02:00:00Z")))
    }

    func testLiveStatsApplyOverlaysScoreAndClock() throws {
        let live = try loadLive("sidearm-mbball-final")
        let game = rockyGame(home: SampleData.rockyMountain, away: georgetown)
        let updated = live.apply(to: game)
        XCTAssertEqual(updated.home.score, 62)
        XCTAssertEqual(updated.away.score, 56)
        XCTAssertEqual(updated.status, .finished)
        XCTAssertEqual(updated.period, "Final")

        var inProgress = live
        inProgress.isComplete = false
        inProgress.period = 2
        inProgress.clockSeconds = 522
        XCTAssertEqual(inProgress.statusText, "8:42 · 2nd Half")
        XCTAssertEqual(inProgress.apply(to: game).status, .live)
        inProgress.period = 4
        XCTAssertEqual(inProgress.statusText, "8:42 · 2OT")
    }

    func testLiveStatsPregameLeavesGameAlone() throws {
        let live = try loadLive("sidearm-football-pregame")
        XCTAssertFalse(live.hasStarted)
        XCTAssertEqual(live.statusText, "Pregame")
        XCTAssertEqual(live.home.name, "Montana Tech")
        XCTAssertEqual(live.away.name, "Marian")
        let game = rockyGame(home: SampleData.montanaTech, away: georgetown)
        XCTAssertEqual(live.apply(to: game), game)
    }

    func testSidearmLinksAndFolders() throws {
        let link = try XCTUnwrap(URL(string: "https://www.umwbulldogs.com/sidearmstats/wbball/summary"))
        XCTAssertTrue(SidearmLiveStats.isSidearmLink(link))
        XCTAssertEqual(SidearmLiveStats.sportFolder(of: link), "wbball")
        XCTAssertEqual(SidearmLiveStats.host(of: link), "umwbulldogs.com")
        XCTAssertFalse(SidearmLiveStats.isSidearmLink(
            URL(string: "https://naiastats.prestosports.com/sports/mbkb/2026-27/boxscores/x.xml")!))

        let page = #"<script>window.livestats_foldername = "rockymountain";window.env_href = "x";</script>"#
        XCTAssertEqual(SidearmLiveStats.folderName(inPage: page), "rockymountain")
    }

    func testFeedMappingCarriesSidearmLinks() throws {
        let mapped = FeedMapper.mapCatalog(try loadFeed(), base: SampleData.schools, now: fixtureNow)
        let linked = mapped.games.filter(\.hasLiveStats)
        XCTAssertFalse(linked.isEmpty, "no SIDEARM live-stats links mapped")
        for game in linked {
            XCTAssertTrue(SidearmLiveStats.isSidearmLink(game.liveStatsURL!), game.longTitle)
        }
        // Montana Tech at Montana Western (MBB, Nov 27): Western's row links SIDEARM.
        let western = try XCTUnwrap(mapped.games.first {
            $0.sport == .mensBasketball && $0.home.school.id == "umw" && $0.away.school.id == "mtech"
        })
        XCTAssertEqual(western.liveStatsURL?.host, "umwbulldogs.com")
    }

    // MARK: Spotlight (Home featuring by sport + time of year)

    private func day(_ iso: String) -> Date { ISO8601DateFormatter().date(from: iso)! }

    func testPostseasonFlagFromFeed() throws {
        let mapped = FeedMapper.mapCatalog(try loadFeed(), base: SampleData.schools, now: fixtureNow)
        let playoffs = mapped.games.filter(\.isPostseason)
        XCTAssertEqual(playoffs.count, 4, "2 first-round + 2 quarterfinal FC football games")
        for g in playoffs {
            XCTAssertEqual(g.sport, .football)
            XCTAssertEqual(g.postseason, "NAIA Football Championship Series")
        }
        XCTAssertFalse(mapped.games.contains { $0.sport != .football && $0.isPostseason })
    }

    func testSeasonPhases() {
        XCTAssertEqual(Sport.football.seasonPhase(on: day("2026-12-02T18:00:00Z")), .postseason)
        XCTAssertEqual(Sport.football.seasonPhase(on: day("2026-10-01T18:00:00Z")), .regular)
        XCTAssertEqual(Sport.football.seasonPhase(on: day("2027-02-01T18:00:00Z")), .off)
        XCTAssertEqual(Sport.mensBasketball.seasonPhase(on: day("2026-11-15T18:00:00Z")), .early)
        XCTAssertEqual(Sport.mensBasketball.seasonPhase(on: day("2026-12-02T18:00:00Z")), .regular)
        XCTAssertEqual(Sport.mensBasketball.seasonPhase(on: day("2027-01-15T18:00:00Z")), .regular)
        XCTAssertEqual(Sport.womensBasketball.seasonPhase(on: day("2027-03-05T18:00:00Z")), .postseason)
        XCTAssertEqual(Sport.softball.seasonPhase(on: day("2027-05-20T18:00:00Z")), .postseason)
        XCTAssertEqual(Sport.baseball.seasonPhase(on: day("2026-12-02T18:00:00Z")), .off)
    }

    func testPlayoffFootballLeadsHomeDuringPlayoffs() throws {
        let mapped = FeedMapper.mapCatalog(try loadFeed(), base: SampleData.schools, now: fixtureNow)
        let hero = try XCTUnwrap(Spotlight.featured(mapped.games, now: fixtureNow))
        XCTAssertEqual(hero.sport, .football, "got \(hero.longTitle)")
        XCTAssertTrue(hero.isPostseason)
        XCTAssertEqual(hero.status, .upcoming)
        // Saturday's earlier kickoff: College of Idaho vs Indiana Wesleyan.
        XCTAssertEqual(hero.home.school.id, "cofi")

        // Basketball tips off sooner, but the playoff games rank ahead of it.
        let ranked = Spotlight.ranked(mapped.games, now: fixtureNow)
        XCTAssertEqual(ranked.prefix(2).map(\.sport), [.football, .football])

        let events = Spotlight.postseasonEvents(mapped.games, now: fixtureNow)
        XCTAssertEqual(events.map(\.name), ["NAIA Football Championship Series"])
        XCTAssertEqual(events[0].games.first?.status, .upcoming)
        XCTAssertEqual(events[0].games.last?.status, .finished)

        XCTAssertEqual(Spotlight.sportOrder(mapped.games, now: fixtureNow).first, .football)
    }

    private func spotlightGame(_ sport: Sport, _ status: GameStatus, at date: Date,
                               postseason: String? = nil) -> Game {
        Game(id: UUID().uuidString, sport: sport,
             home: GameTeamSide(school: SampleData.montanaTech, score: nil, record: nil, rank: nil),
             away: GameTeamSide(school: SampleData.carroll, score: nil, record: nil, rank: nil),
             date: date, status: status, period: nil, venue: nil, videoURL: nil, hlsURL: nil,
             statsURL: nil, isConference: true, postseason: postseason)
    }

    func testLiveGameBeatsPlayoffGameAWeekAway() {
        let now = day("2026-12-03T03:00:00Z")
        let live = spotlightGame(.womensBasketball, .live, at: now.addingTimeInterval(-1800))
        let nextWeek = spotlightGame(.football, .upcoming, at: now.addingTimeInterval(8 * 86400),
                                     postseason: "NAIA Football Championship Series")
        let thisWeek = spotlightGame(.football, .upcoming, at: now.addingTimeInterval(2 * 86400),
                                     postseason: "NAIA Football Championship Series")
        XCTAssertEqual(Spotlight.featured([nextWeek, live], now: now)?.id, live.id)
        XCTAssertEqual(Spotlight.featured([thisWeek, live], now: now)?.id, thisWeek.id)
    }

    func testInSeasonSportOutranksOffSeasonSport() {
        let now = day("2027-01-20T18:00:00Z")   // basketball season, football off
        let hoops = spotlightGame(.mensBasketball, .upcoming, at: now.addingTimeInterval(86400))
        let football = spotlightGame(.football, .upcoming, at: now.addingTimeInterval(86400))
        XCTAssertEqual(Spotlight.featured([football, hoops], now: now)?.id, hoops.id)
    }

    func testFavoritesBoostAndFallback() {
        let now = day("2027-01-20T18:00:00Z")
        var mine = spotlightGame(.womensBasketball, .upcoming, at: now.addingTimeInterval(2 * 86400))
        mine.home.school = SampleData.rockyMountain
        let other = spotlightGame(.mensBasketball, .upcoming, at: now.addingTimeInterval(86400))
        XCTAssertEqual(Spotlight.featured([other, mine], now: now)?.id, other.id)
        XCTAssertEqual(Spotlight.featured([other, mine], now: now, favorites: ["rocky"])?.id, mine.id)

        // Nothing inside the spotlight window: still show the next game.
        let far = spotlightGame(.baseball, .upcoming, at: now.addingTimeInterval(40 * 86400))
        XCTAssertEqual(Spotlight.featured([far], now: now)?.id, far.id)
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

    // MARK: Doubleheaders

    private func dhGame(_ id: String, _ sport: Sport, home: School, away: School, at date: Date) -> Game {
        Game(id: id, sport: sport,
             home: GameTeamSide(school: home), away: GameTeamSide(school: away),
             date: date, status: .upcoming)
    }

    func testDoubleheaderPairsWomenAndMenSameGymSameDay() {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: "America/Denver")!
        let w = dhGame("w", .womensBasketball, home: SampleData.montanaTech, away: SampleData.carroll,
                       at: day("2027-01-15T00:30:00Z"))   // 5:30 PM MST
        let m = dhGame("m", .mensBasketball, home: SampleData.montanaTech, away: SampleData.carroll,
                       at: day("2027-01-15T02:30:00Z"))   // 7:30 PM MST, same local day
        let pair = Doubleheader.pair(for: m, in: [m, w], calendar: cal)
        XCTAssertEqual(pair?.map(\.id), ["w", "m"], "tip-off order: women's first")
        XCTAssertEqual(Doubleheader.pair(for: w, in: [m, w], calendar: cal)?.map(\.id), ["w", "m"])
    }

    func testDoubleheaderNeedsSameGymOpponentDayAndPartnerSport() {
        let cal = Calendar(identifier: .gregorian)
        let t0 = day("2027-01-15T18:00:00Z")
        let m = dhGame("m", .mensBasketball, home: SampleData.montanaTech, away: SampleData.carroll, at: t0)
        let swapped = dhGame("s", .womensBasketball, home: SampleData.carroll, away: SampleData.montanaTech, at: t0)
        let otherFoe = dhGame("o", .womensBasketball, home: SampleData.montanaTech, away: SampleData.providence, at: t0)
        let nextDay = dhGame("n", .womensBasketball, home: SampleData.montanaTech, away: SampleData.carroll,
                             at: t0.addingTimeInterval(86400))
        let sameSport = dhGame("x", .mensBasketball, home: SampleData.montanaTech, away: SampleData.carroll, at: t0)
        let volleyball = dhGame("v", .volleyball, home: SampleData.montanaTech, away: SampleData.carroll, at: t0)
        XCTAssertNil(Doubleheader.pair(for: m, in: [m, swapped, otherFoe, nextDay, sameSport, volleyball], calendar: cal))
    }

    func testSampleDataHasTonightsDoubleheader() {
        let pair = Doubleheader.pair(for: SampleData.liveGame, in: SampleData.allGames)
        XCTAssertEqual(pair?.map(\.sport), [.womensBasketball, .mensBasketball])
    }

    /// Football affiliates (C of I, Eastern Oregon, ...) play Frontier football
    /// only; basketball sample games and standings use the 12 full members.
    func testSampleBasketballUsesOnlyFullMembers() {
        let affiliates = SampleData.footballAffiliateIDs
        XCTAssertEqual(SampleData.schools.count, 17)
        XCTAssertEqual(SampleData.schools.filter { affiliates.contains($0.id) }.count, 5)
        let hoops: Set<Sport> = [.mensBasketball, .womensBasketball]
        for game in SampleData.allGames where hoops.contains(game.sport) {
            XCTAssertFalse(affiliates.contains(game.home.school.id), game.id)
            XCTAssertFalse(affiliates.contains(game.away.school.id), game.id)
        }
        for table in SampleData.standings where hoops.contains(table.sport) {
            XCTAssertEqual(table.rows.count, 12, table.id)
            XCTAssertTrue(table.rows.allSatisfy { !affiliates.contains($0.school.id) }, table.id)
        }
    }

    /// Every football affiliate appears, and each division is a full
    /// round robin (conference wins equal conference losses).
    func testSampleFootballStandingsListEveryTeam() {
        let table = SampleData.footballStandings
        let ids = Set(table.rows.map(\.school.id))
        XCTAssertTrue(SampleData.footballAffiliateIDs.isSubset(of: ids))
        XCTAssertEqual(table.rows.filter { $0.division == "West" }.count, 7)
        XCTAssertEqual(table.rows.filter { $0.division == "East" }.count, 7)
        let west = table.rows.filter { $0.division == "West" }.map { $0.conferenceRecord.split(separator: "-").compactMap { Int($0) } }
        XCTAssertEqual(west.map { $0[0] }.reduce(0, +), west.map { $0[1] }.reduce(0, +))
    }

    // MARK: Cascade Conference (cascadeconference.org)

    private func cascade() throws -> (schools: [School], games: [Game]) {
        let feed = try JSONDecoder().decode([FeedGame].self, from: fixture("cascade-calendar", "json"))
        return FeedMapper.mapCatalog(feed, base: CascadeSample.schools,
                                     now: ISO8601DateFormatter().date(from: "2026-12-03T20:00:00Z")!,
                                     conference: Conferences.cascade)
    }

    func testCascadeCalendarMapsEveryMemberAndSport() throws {
        let mapped = try cascade()
        let ids = Set(mapped.games.flatMap { [$0.home.school.id, $0.away.school.id] })
        for member in Conferences.cascade.fullMembers {
            XCTAssertTrue(ids.contains(member), "missing \(member)")
        }
        XCTAssertFalse(ids.contains { $0.hasPrefix("cascade-") })
        let sports = Set(mapped.games.map(\.sport))
        XCTAssertTrue(sports.isSuperset(of: [.mensBasketball, .womensBasketball, .volleyball, .mensSoccer, .womensSoccer]))
    }

    func testCascadeFinalScoreAndHostLinks() throws {
        let games = try cascade().games
        let g = try XCTUnwrap(games.first {
            $0.sport == .volleyball && $0.home.school.id == "tesc" && $0.away.school.id == "nu"
        })
        XCTAssertEqual(g.status, .finished)
        XCTAssertEqual(g.home.score, 0)
        XCTAssertEqual(g.away.score, 3)
        let box = games.compactMap(\.statsURL).filter { $0.absoluteString.contains("boxscore") }
        XCTAssertFalse(box.isEmpty)
        // Relative links resolve to the Cascade's own site (a few point at a school site).
        XCTAssertFalse(box.contains { $0.host == "fcsports.org" })
        XCTAssertGreaterThan(box.filter { $0.host == "cascadeconference.org" }.count, box.count / 2)
        XCTAssertTrue(box.contains(where: Conferences.isConferenceSite))
    }

    func testCascadePostseasonNamesSaySport() throws {
        let names = Set(try cascade().games.compactMap(\.postseason))
        XCTAssertTrue(names.contains("NAIA Volleyball Championships"), "\(names)")
        XCTAssertTrue(names.contains("Women's Soccer Championships Presented by U.S. Bank"), "\(names)")
        XCTAssertTrue(names.contains("CCC Volleyball Tournament sponsored by US Bank"), "\(names)")
        XCTAssertEqual(FeedMapper.withSport("Postseason", .mensSoccer), "Men's Soccer · Postseason")
        XCTAssertEqual(FeedMapper.withSport("NAIA Football Championship Series", .football), "NAIA Football Championship Series")
    }

    func testCascadeStandingsStripClinchMarks() throws {
        let vbHTML = String(decoding: try fixture("standings-cascade-wvball", "html"), as: UTF8.self)
        let vb = try XCTUnwrap(StandingsParser.parse(html: vbHTML, sport: .volleyball, schools: CascadeSample.schools))
        XCTAssertEqual(vb.rows.count, 11)
        let cofi = try XCTUnwrap(vb.rows.first { $0.school.id == "cofi" })
        XCTAssertEqual(cofi.school.name, "College of Idaho")
        XCTAssertEqual(cofi.conferenceRecord, "18-2")
        XCTAssertEqual(cofi.overallRecord, "26-3")
        XCTAssertTrue(cofi.clinched)
        XCTAssertTrue(try XCTUnwrap(vb.rows.first { $0.school.id == "eou" }).clinched)
        XCTAssertFalse(try XCTUnwrap(vb.rows.first { $0.school.id == "corban" }).clinched)

        let msocHTML = String(decoding: try fixture("standings-cascade-msoc", "html"), as: UTF8.self)
        let msoc = try XCTUnwrap(StandingsParser.parse(html: msocHTML, sport: .mensSoccer, schools: CascadeSample.schools))
        let rocky = try XCTUnwrap(msoc.rows.first)
        XCTAssertEqual(rocky.school.id, "rocky")
        XCTAssertEqual(rocky.conferenceRecord, "11-0-1")
        XCTAssertTrue(rocky.clinched)
    }

    func testConferencesAndSampleSets() {
        XCTAssertEqual(Set(Conferences.all.map(\.id)).count, Conferences.all.count)
        XCTAssertEqual(Conferences.byID("cascade")?.host, "cascadeconference.org")
        XCTAssertNil(Conferences.byID("nope"))
        // Only Frontier and Cascade have demo games; the rest are live-only.
        for c in [Conferences.frontier, Conferences.cascade] {
            XCTAssertTrue(c.affiliates.keys.allSatisfy { !c.fullMembers.contains($0) })
            let set = SampleData.set(for: c)
            XCTAssertFalse(set.games.isEmpty)
            let ids = Set(set.schools.map(\.id))
            for g in set.games where g.isConference {
                XCTAssertTrue(ids.contains(g.home.school.id) && ids.contains(g.away.school.id), g.id)
            }
        }
        XCTAssertEqual(SampleData.set(for: Conferences.cascade).standings.map(\.sport),
                       [.mensBasketball, .womensBasketball, .volleyball, .mensSoccer, .womensSoccer, .beachVolleyball])
    }

    // MARK: Every sport on both sites

    func testEverySportOnBothSitesMaps() {
        let frontier = ["football", "mbball", "wbball", "wvball", "baseball", "softball",
                        "mcross", "wcross", "mgolf", "wgolf", "mitrack", "witrack", "mtrack", "wtrack"]
        let cascade = ["baseball", "mbball", "wbball", "wvball", "wbvball", "msoc", "wsoc", "softball",
                       "cross", "track", "mgolf", "wgolf", "wrestling", "wwr"]
        for path in frontier + cascade {
            XCTAssertNotNil(FeedMapper.sport(fromShortname: path), path)
        }
        XCTAssertEqual(FeedMapper.sport(fromShortname: "wrestling"), .wrestling)
        XCTAssertEqual(FeedMapper.sport(fromShortname: "wwr"), .womensWrestling)
        XCTAssertEqual(FeedMapper.sport(fromShortname: "wbvball"), .beachVolleyball)
        XCTAssertEqual(Set(Sport.allCases.map(\.calendarPath)).count, Sport.allCases.count)
        for c in Conferences.all {
            for s in c.standingsSports { XCTAssertNotNil(s.calendarPath) }
        }
    }

    func testMeetPlacings() {
        XCTAssertEqual(FeedMapper.placing("3rd of 11 Teams"), "3rd of 11 Teams")
        XCTAssertEqual(FeedMapper.placing("4th/9"), "4th/9")
        XCTAssertEqual(FeedMapper.placing("T6 of 8"), "T6 of 8")
        XCTAssertEqual(FeedMapper.placing("Women: 5th / Men: 7th "), "Women: 5th / Men: 7th")
        XCTAssertEqual(FeedMapper.placing("No Team Score"), "No Team Score")
        XCTAssertNil(FeedMapper.placing("7:20 p.m."))
        XCTAssertNil(FeedMapper.placing("TBA"))
        XCTAssertNil(FeedMapper.placing("All Day"))
        XCTAssertNil(FeedMapper.placing(nil))
    }

    func testMeetsGroupIntoOneCardPerEvent() throws {
        let feed = try JSONDecoder().decode([FeedGame].self, from: try fixture("calendar-meets", "json"))
        XCTAssertEqual(feed.count, 10)
        let games = FeedMapper.mapCatalog(feed, base: SampleData.schools, now: fixtureNow,
                                          conference: Conferences.frontier).games
        XCTAssertEqual(games.count, 6)
        XCTAssertTrue(games.allSatisfy(\.isMeet))

        let mxc = try XCTUnwrap(games.first { $0.sport == .mensCrossCountry })
        XCTAssertEqual(mxc.meet, "MSU Bobcat Twilight")
        XCTAssertEqual(mxc.title, "MSU Bobcat Twilight")
        XCTAssertEqual(mxc.status, .finished)
        XCTAssertEqual(mxc.entries.map(\.school.id), ["rocky", "mtech", "umw"])
        XCTAssertEqual(mxc.entries.first?.result, "3rd of 11 Teams")
        XCTAssertEqual(mxc.statsURL?.host, "competitivetiming.com")
        XCTAssertFalse(mxc.allDay)
        XCTAssertTrue(mxc.involves("umw"))

        let wxc = try XCTUnwrap(games.first { $0.sport == .womensCrossCountry })
        XCTAssertEqual(wxc.entries.first?.school.id, "mtech")
        XCTAssertNil(try XCTUnwrap(wxc.entries.first { $0.school.id == "umw" }).result) // "7:20 p.m." is a time

        let golf = try XCTUnwrap(games.first { $0.sport == .womensGolf })
        XCTAssertEqual(golf.meet, "NDGA Fall Invite Round 1")
        XCTAssertEqual(golf.status, .finished)
        XCTAssertEqual(golf.entries.map(\.result), ["3rd of 5"])

        let track = try XCTUnwrap(games.first { $0.sport == .mensIndoorTrack })
        XCTAssertEqual(track.meet, "Mike Thorson Open")
        XCTAssertEqual(track.status, .upcoming)
        XCTAssertTrue(track.allDay)
        XCTAssertEqual(track.entries.map(\.school.id), ["vcsu"])
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = Conferences.frontier.timeZone
        XCTAssertEqual(cal.component(.day, from: track.date), 4)

        // A regular-season meet never outranks a conference game at the same time.
        let game = try XCTUnwrap(SampleData.allGames.first { $0.status == .upcoming && !$0.isMeet })
        let before = game.date.addingTimeInterval(-3600)
        var meetThen = track
        meetThen.date = game.date
        XCTAssertGreaterThan(try XCTUnwrap(Spotlight.score(game, now: before)),
                             try XCTUnwrap(Spotlight.score(meetThen, now: before)))
    }

    func testCascadeBeachVolleyballStandings() throws {
        let html = String(decoding: try fixture("standings-cascade-wbvball", "html"), as: UTF8.self)
        let t = try XCTUnwrap(StandingsParser.parse(html: html, sport: .beachVolleyball, schools: CascadeSample.schools))
        XCTAssertEqual(t.rows.count, 6)
        XCTAssertEqual(t.rows.first?.school.id, "sou")
        XCTAssertEqual(t.rows.first?.conferenceRecord, "14-1")
        XCTAssertEqual(t.rows.first?.overallRecord, "24-3")
        XCTAssertEqual(t.rows.first?.clinched, true)
        XCTAssertFalse(try XCTUnwrap(t.rows.first { $0.school.id == "corban" }).clinched)
        XCTAssertEqual(t.rows.first { $0.school.id == "simpson" }?.conferenceRecord, "0-15")
        XCTAssertTrue(Conferences.cascade.standingsSports.contains(.beachVolleyball))
        XCTAssertEqual(Conferences.cascade.affiliates["simpson"], [.beachVolleyball])
    }

    func testRSSGuessesNewSports() {
        XCTAssertEqual(RSSParser.guessSport(from: "Raiders Win Clackamas Open Wrestling Title"), .wrestling)
        XCTAssertEqual(RSSParser.guessSport(from: "Women's Wrestling Ranked No. 1"), .womensWrestling)
        XCTAssertEqual(RSSParser.guessSport(from: "Corban Beach Volleyball Schedule Released"), .beachVolleyball)
        XCTAssertEqual(RSSParser.guessSport(from: "Volleyball Falls in Five"), .volleyball)
        XCTAssertEqual(RSSParser.guessSport(from: "Women's Cross Country Fourth at Regional"), .womensCrossCountry)
        XCTAssertEqual(RSSParser.guessSport(from: "Cross Country Teams Head to Nationals"), .crossCountry)
    }

    // MARK: - All-NAIA conferences (tools/naia/data.mjs)

    func testEveryConferenceIsComplete() {
        XCTAssertEqual(Edition.conferences.map(\.id), Conferences.all.map(\.id))
        XCTAssertTrue(Edition.picksConference)
        XCTAssertEqual(Edition.conference(nil).id, "frontier")
        XCTAssertEqual(Conferences.all.count, 20)
        let wheel = Conferences.all.map(\.shortName)
        XCTAssertEqual(wheel, wheel.sorted { $0.localizedCaseInsensitiveCompare($1) == .orderedAscending })
        var names: [String: String] = [:]
        for c in Conferences.all {
            let schools = SampleData.set(for: c).schools
            let ids = Set(schools.map(\.id))
            XCTAssertEqual(ids.count, schools.count, "\(c.id): a school twice")
            XCTAssertTrue(c.affiliates.keys.allSatisfy { !c.fullMembers.contains($0) }, c.id)
            for id in c.fullMembers.union(c.affiliates.keys).union(c.schoolIDs.values).union(c.schoolNames.values) {
                XCTAssertTrue(ids.contains(id), "\(c.id): no school \(id)")
            }
            for sport in c.standingsSports { XCTAssertNotNil(c.standingsPath(for: sport), "\(c.id) \(sport)") }
            XCTAssertTrue(c.id.allSatisfy { $0.isLetter && $0.isLowercase }, c.id)  // relay route
            // A school in two conferences is one school, so favorites follow it.
            for school in schools {
                if let name = names[school.id] { XCTAssertEqual(name, school.name, school.id) } else { names[school.id] = school.name }
            }
        }
    }

    func testNAIASportShortnames() {
        let expected: [String: Sport] = [
            "fb": .football, "wbb": .womensBasketball, "vball": .volleyball, "wvb": .volleyball,
            "beachvolleyball": .beachVolleyball, "mwres": .wrestling, "MWRES": .wrestling, "mwrestling": .wrestling,
            "wwrestling": .womensWrestling, "wwrest": .womensWrestling,
            "mitrackfield": .mensIndoorTrack, "witrackfield": .womensIndoorTrack,
        ]
        for (path, sport) in expected { XCTAssertEqual(FeedMapper.sport(fromShortname: path), sport, path) }
        XCTAssertNil(FeedMapper.sport(fromShortname: "mswim"))
        XCTAssertNil(FeedMapper.sport(fromShortname: nil))
        XCTAssertEqual(Conferences.riverstates.standingsPath(for: .womensBasketball), "wbb")
        XCTAssertEqual(Conferences.sun.standingsPath(for: .football), "fb")
        XCTAssertEqual(Conferences.kcac.standingsPath(for: .football), "football")
        XCTAssertEqual(Conferences.sun.schoolID(named: "webber INT'L"), "webber")
    }

    private func naiaStandings(_ name: String, _ sport: Sport, _ c: Conference) throws -> StandingsTable {
        let html = String(decoding: try fixture(name, "html"), as: UTF8.self)
        let table = try XCTUnwrap(StandingsParser.parse(html: html, sport: sport,
                                                        schools: SampleData.set(for: c).schools, conference: c))
        XCTAssertFalse(table.rows.contains { $0.school.id.hasPrefix("st-") }, "\(name): a school not matched")
        return table
    }

    func testGSACStandingsLinkedNamesAndMarks() throws {
        // Logo, then the linked name, then "-- xyz" marks and a "[#7]" rank.
        let t = try naiaStandings("standings-gsac-wsoc", .womensSoccer, Conferences.gsac)
        XCTAssertEqual(t.rows.count, 10)
        let erau = t.rows[0]
        XCTAssertEqual(erau.school.id, "erau")
        XCTAssertEqual(erau.rank, 7)
        XCTAssertTrue(erau.clinched)
        XCTAssertEqual(erau.conferenceRecord, "12-0-1")
        XCTAssertEqual(erau.overallRecord, "16-0-3")
        XCTAssertFalse(try XCTUnwrap(t.rows.first { $0.school.id == "soka" }).clinched)
    }

    func testSoonerStandingsCapitalMarksAndPercentColumns() throws {
        // "Texas Wesleyan X Y"; columns School | SAC | % | Overall | %.
        let t = try naiaStandings("standings-sooner-baseball", .baseball, Conferences.sooner)
        let tw = try XCTUnwrap(t.rows.first)
        XCTAssertEqual(tw.school.id, "txwes")
        XCTAssertTrue(tw.clinched)
        XCTAssertEqual(tw.conferenceRecord, "22-5")
        XCTAssertEqual(tw.overallRecord, "43-12")
        let macu = try XCTUnwrap(t.rows.first { $0.school.id == "macu" })
        XCTAssertFalse(macu.clinched)
        XCTAssertEqual(macu.overallRecord, "43-15")
    }

    func testSSACSoccerStandingsHaveNoOverallColumn() throws {
        // Columns School | CPts | Conf.
        let t = try naiaStandings("standings-ssac-msoc", .mensSoccer, Conferences.ssac)
        let first = try XCTUnwrap(t.rows.first)
        XCTAssertEqual(first.school.id, "faulkner")
        XCTAssertEqual(first.conferenceRecord, "10-1")
        XCTAssertEqual(first.overallRecord, "—")
        XCTAssertEqual(StandingsParser.recordColumns(["school", "cpts", "conf"]).conference, 2)
        XCTAssertNil(StandingsParser.recordColumns(["school", "cpts", "conf"]).overall)
        XCTAssertEqual(StandingsParser.recordColumns(["school", "sac", "%", "overall", "%"]).overall, 3)
        XCTAssertEqual(StandingsParser.recordColumns(["school", "sun", "ovr"]).overall, 2)
        XCTAssertEqual(StandingsParser.recordColumns([]).conference, 1)
    }

    func testRiverStatesAndSunStandingsUseTheSitesOwnNames() throws {
        let rs = try naiaStandings("standings-riverstates-wbb", .womensBasketball, Conferences.riverstates)
        XCTAssertEqual(Set(rs.rows.map(\.school.id)), Conferences.riverstates.fullMembers)
        XCTAssertEqual(rs.rows.first?.school.id, "riogrande")
        let sun = try naiaStandings("standings-sun-beachvolleyball", .beachVolleyball, Conferences.sun)
        XCTAssertTrue(Set(sun.rows.map(\.school.id)).isSuperset(of:
            ["mobile", "loyolano", "brenau", "truett", "spartanburg", "williamcarey", "ncf"]))
        XCTAssertEqual(sun.rows.first?.school.id, "ncf")
    }

    func testSunAndRiverStatesCalendarsMapTheirOwnSportCodes() throws {
        // Before the Nov 28 football playoff, which the feed never scored.
        let now = ISO8601DateFormatter().date(from: "2026-11-27T20:00:00Z")!
        let sunFeed = try JSONDecoder().decode([FeedGame].self, from: fixture("sun-calendar", "json"))
        let sun = FeedMapper.mapCatalog(sunFeed, base: SampleData.set(for: Conferences.sun).schools,
                                        now: now, conference: Conferences.sun)
        XCTAssertTrue(Set(sun.games.map(\.sport)).isSuperset(of: [.football, .volleyball, .mensBasketball, .womensBasketball]))
        XCTAssertFalse(sun.schools.contains { $0.id.hasPrefix("sun-") })
        // St. Thomas and Southeastern meet at the NAIA volleyball championships.
        XCTAssertEqual(sun.games.filter { $0.sport == .volleyball && $0.involves("stthomasfl") && $0.involves("southeastern") }.count, 1)

        let rsFeed = try JSONDecoder().decode([FeedGame].self, from: fixture("riverstates-calendar", "json"))
        let rs = FeedMapper.mapCatalog(rsFeed, base: SampleData.set(for: Conferences.riverstates).schools,
                                       now: now, conference: Conferences.riverstates)
        XCTAssertTrue(rs.games.contains { $0.sport == .womensBasketball })
        XCTAssertTrue(rs.games.contains { $0.sport == .volleyball })
        XCTAssertFalse(rs.schools.contains { $0.id.hasPrefix("riverstates-") })
    }

    // MARK: PrestoSports (iCalendar feeds)

    private func presto(_ name: String, _ c: Conference, now: String) throws -> (rows: [FeedGame], ids: [String: Int], now: Date) {
        let ics = String(decoding: try fixture(name, "ics"), as: UTF8.self)
        let date = ISO8601DateFormatter().date(from: now)!
        let rows = PrestoCalendar.feedGames(from: ics, conference: c, schools: SampleData.set(for: c).schools, now: date)
        return (rows, Dictionary(uniqueKeysWithValues: c.schoolIDs.map { ($0.value, $0.key) }), date)
    }

    func testPrestoConferencesAreComplete() {
        let presto = Conferences.all.filter { $0.platform == .presto }
        XCTAssertEqual(presto.map(\.id).sorted(),
                       ["aac", "amc", "calpac", "ccac", "continental", "crossroads", "gpac", "hbcuac", "heart", "redriver", "whac"])
        for c in presto {
            XCTAssertFalse(c.prestoSports.isEmpty, c.id)
            XCTAssertTrue(c.prestoSports.allSatisfy { PrestoCalendar.code(for: $0) != nil }, c.id)
            XCTAssertTrue(c.standingsSports.isEmpty, c.id)
            XCTAssertEqual(Set(c.schoolIDs.values), c.fullMembers.union(c.affiliates.keys), c.id)
            XCTAssertEqual(c.newsURL.absoluteString, "https://\(c.host)/landing/headlines-featured?feed=rss_2.0")
            XCTAssertFalse(Conferences.isConferenceSite(URL(string: "https://\(c.host)/sports/mbkb/2026-27/boxscores/x.xml")!))
        }
        XCTAssertEqual(Conferences.frontier.newsURL.absoluteString, "https://fcsports.org/rss.aspx")
        XCTAssertTrue(Conferences.isConferenceSite(URL(string: "https://fcsports.org/boxscore.aspx?id=1")!))
        XCTAssertEqual(PrestoCalendar.url(for: .mensBasketball, conference: Conferences.whac,
                                          now: ISO8601DateFormatter().date(from: "2026-12-04T15:00:00Z")!)?.absoluteString,
                       "https://whac.net/sports/mbkb/2026-27/schedule?print=ical")
        XCTAssertEqual(PrestoCalendar.season(on: ISO8601DateFormatter().date(from: "2027-03-01T12:00:00Z")!,
                                             in: TimeZone(identifier: "America/Chicago")!), "2026-27")
        XCTAssertNil(PrestoCalendar.code(for: .mensGolf))
        // Same game id on iOS and Android (Android's test checks the same numbers).
        XCTAssertEqual(PrestoCalendar.stableID("licpyd8473rfgtvf@prestosports.com"), 2_110_990_980)
        XCTAssertEqual(PrestoCalendar.stableID("1tasc4kw78zj052g@prestosports.com"), 431_181_865)
    }

    func testPrestoWHACBasketball() throws {
        let c = Conferences.whac
        let (rows, ids, now) = try presto("presto-whac-mbkb", c, now: "2026-11-19T00:00:00Z")
        XCTAssertEqual(rows.count, 6)

        // A date-only game away at a non-member.
        let tba = rows[0]
        XCTAssertEqual(tba.school?.id, ids["umd"])
        XCTAssertEqual(tba.locationIndicator, "A")
        XCTAssertNil(tba.opponent?.id)
        XCTAssertEqual(tba.opponent?.title, "Cleveland State University")
        XCTAssertEqual(tba.allDay, true)
        XCTAssertNil(tba.dateUTC)
        XCTAssertEqual(tba.date, "2026-11-06T00:00:00")
        XCTAssertEqual(tba.location, "Wolstein Center (Cleveland, Ohio)")
        XCTAssertEqual(tba.sport?.shortname, Sport.mensBasketball.calendarPath)

        // A member at home: its score is the second one.
        let home = rows[1]
        XCTAssertEqual(home.id, 2_110_990_980)
        XCTAssertEqual(home.school?.id, ids["rochesterchristian"])
        XCTAssertEqual(home.locationIndicator, "H")
        XCTAssertEqual(home.result?.teamScore?.value, 79)
        XCTAssertEqual(home.result?.opponentScore?.value, 94)
        XCTAssertEqual(home.opponent?.title, "Spring Arbor (MI)")
        XCTAssertEqual(home.dateUTC, "2026-11-06T17:30:00")
        XCTAssertEqual(home.date, "2026-11-06T12:30:00")
        XCTAssertEqual(home.location, "Chick-Fil-A of Auburn Hills Homecoming Classic / Garth Pleasant Arena / Rochester Hills, MI")
        XCTAssertEqual(home.result?.boxscore?.url, "/links/mrf4d2")
        XCTAssertEqual(home.type, "R")
        XCTAssertEqual(home.isConference, false)

        // Neutral site, the event's own location.
        XCTAssertEqual(rows[2].school?.id, ids["madonna"])
        XCTAssertEqual(rows[2].locationIndicator, "N")
        XCTAssertEqual(rows[2].result?.teamScore?.value, 79)
        XCTAssertEqual(rows[2].location, "Bernie Holowicki Classic")

        // Away win in overtime; "Final - OT" isn't part of the venue.
        XCTAssertEqual(rows[3].school?.id, ids["cleary"])
        XCTAssertEqual(rows[3].locationIndicator, "A")
        XCTAssertEqual(rows[3].result?.teamScore?.value, 100)
        XCTAssertEqual(rows[3].location, "Gunden Gymnasium | Goshen, IN")

        // Two members: one row, a conference game. Entities decoded.
        XCTAssertEqual(rows[4].isConference, true)
        XCTAssertEqual(rows[4].opponent?.id, ids["ltu"])
        XCTAssertEqual(rows[5].location, "Sturrus Sports & Fitness Center (Grand Rapids, Mich.)")

        let mapped = FeedMapper.mapCatalog(rows, base: SampleData.set(for: c).schools, now: now, conference: c)
        XCTAssertEqual(mapped.games.count, 5) // the unscored date-only game is long past
        let game = try XCTUnwrap(mapped.games.first { $0.home.school.id == "cleary" && $0.away.school.id == "ltu" })
        XCTAssertEqual(game.home.score, 68)
        XCTAssertEqual(game.away.score, 85)
        XCTAssertEqual(game.status, .finished)
        XCTAssertTrue(game.isConference)
        XCTAssertEqual(game.statsURL?.absoluteString, "https://whac.net/sports/mbkb/2026-27/boxscores/20261121_1tas.xml")
        XCTAssertFalse(mapped.schools.contains { $0.id.hasPrefix("whac-") })
        let neutral = try XCTUnwrap(mapped.games.first { $0.involves("madonna") })
        XCTAssertEqual(neutral.home.school.name, "Union Commonwealth") // the row is Madonna's, at a neutral site
    }

    func testPrestoNamesThatContainAt() throws {
        let c = Conferences.hbcuac
        let (rows, ids, now) = try presto("presto-hbcuac-mbkb", c, now: "2026-11-25T00:00:00Z")
        XCTAssertEqual(rows.count, 4)
        XCTAssertEqual(rows[0].school?.id, ids["suno"])
        XCTAssertEqual(rows[0].opponent?.title, "New Orleans")
        XCTAssertEqual(rows[0].locationIndicator, "A")
        XCTAssertEqual(rows[0].location, "Lakefront Arena")
        XCTAssertEqual(rows[1].school?.id, ids["suno"])
        XCTAssertEqual(rows[1].opponent?.id, ids["voorhees"])
        XCTAssertEqual(rows[1].locationIndicator, "H")
        XCTAssertEqual(rows[1].result?.teamScore?.value, 89)
        XCTAssertEqual(rows[1].isConference, true)
        XCTAssertEqual(rows[2].locationIndicator, "N")
        XCTAssertEqual(Set([rows[2].school?.id, rows[2].opponent?.id]), Set([ids["suno"], ids["fisk"]]))
        XCTAssertEqual(rows[3].school?.id, ids["fisk"])
        XCTAssertEqual(rows[3].opponent?.title, "Cumberland (TN)")

        let mapped = FeedMapper.mapCatalog(rows, base: SampleData.set(for: c).schools, now: now, conference: c)
        XCTAssertEqual(mapped.games.filter { $0.status == .upcoming }.count, 2)
        XCTAssertEqual(mapped.games.first { $0.status == .finished }?.home.school.id, "suno")
    }

    func testPrestoPlayoffs() throws {
        let c = Conferences.gpac
        let (rows, ids, now) = try presto("presto-gpac-fball", c, now: "2026-12-01T00:00:00Z")
        XCTAssertEqual(rows.count, 3)
        XCTAssertEqual(rows[0].school?.id, ids["nwciowa"])
        XCTAssertEqual(rows[0].type, "P")
        XCTAssertEqual(rows[0].tournament?.title, "2026 NAIA Football Championship Series - First Round")
        XCTAssertEqual(rows[0].location, "Adair-Austin Stadium, Wichita, Kan.")
        XCTAssertEqual(rows[1].tournament?.title, "NAIA Football Championship Series – Second Round")
        XCTAssertEqual(rows[1].isConference, false) // two members, but a playoff
        XCTAssertEqual(rows[1].school?.id, ids["morningside"])
        XCTAssertEqual(rows[2].media?.stats?.url, "https://prestolivestats.com/trsxf0cbff3yjwgx/c0usguk3709hjw7g")
        XCTAssertNil(rows[2].result?.boxscore)

        let mapped = FeedMapper.mapCatalog(rows, base: SampleData.set(for: c).schools, now: now, conference: c)
        let next = try XCTUnwrap(mapped.games.first { $0.status == .upcoming })
        XCTAssertEqual(next.away.school.id, "morningside")
        XCTAssertEqual(next.postseason, "NAIA Football Championship Series - Quarterfinals")
        XCTAssertEqual(mapped.games.first?.postseason, "NAIA Football Championship Series - First Round")
    }

    func testPrestoSkipsCanceledAndPostponedGames() throws {
        let c = Conferences.aac
        let (rows, ids, _) = try presto("presto-aac-wsoc", c, now: "2026-08-25T00:00:00Z")
        XCTAssertEqual(rows.count, 4) // canceled and postponed games are left out
        XCTAssertEqual(rows[0].type, "S") // "Scrimmage - Younts Stadium"
        XCTAssertEqual(rows[0].school?.id, ids["columbiasc"])
        XCTAssertEqual(rows[1].school?.id, ids["bluefield"]) // a forfeit still counts
        XCTAssertEqual(rows[1].result?.teamScore?.value, 0)
        XCTAssertEqual(rows[1].result?.opponentScore?.value, 1)
        XCTAssertNil(rows[1].location)
        XCTAssertEqual(rows[2].location, "Columbia, SC - Younts Stadium")
        XCTAssertEqual(rows[3].school?.id, ids["bryan"]) // tentative, but scored
        XCTAssertEqual(rows[3].location, "Bryan College, Dayton, Tenn.")
    }

    // MARK: school wheel

    func testSchoolWheelListsEveryMemberOnce() {
        let all = SchoolDirectory.all
        XCTAssertEqual(all.count, Set(all.map(\.id)).count)
        for c in Conferences.all {
            for id in c.fullMembers {
                let entry = SchoolDirectory.entry(id)
                XCTAssertNotNil(entry, "\(id) is missing")
                XCTAssertTrue(entry?.conference.fullMembers.contains(id) ?? false, "\(id) opens \(entry?.conference.id ?? "-")")
            }
            for id in c.affiliates.keys { XCTAssertNotNil(SchoolDirectory.entry(id), "\(id) is missing") }
        }
        let names = all.map(\.school.name)
        XCTAssertEqual(names, names.sorted { $0.localizedCaseInsensitiveCompare($1) == .orderedAscending })
        // Arizona Christian plays Frontier football but belongs to the GSAC.
        XCTAssertEqual(SchoolDirectory.entry("acu")?.conference.id, "gsac")
        XCTAssertEqual(SchoolDirectory.entry("carroll")?.conference.id, "frontier")
        XCTAssertEqual(SchoolDirectory.entry("carroll")?.initial, "C")
        XCTAssertTrue(all.allSatisfy { $0.initial.isLetter }, "every school files under a letter")
    }

    func testSchoolSearchMatchesNamesAndConferences() {
        XCTAssertTrue(SchoolDirectory.search("fighting saints").contains { $0.id == "carroll" })
        XCTAssertEqual(Set(SchoolDirectory.search("WHAC").map(\.id)), Conferences.whac.fullMembers)
        XCTAssertEqual(SchoolDirectory.search("  ").count, SchoolDirectory.all.count)
        XCTAssertTrue(SchoolDirectory.search("zzzz").isEmpty)
    }

    // MARK: YouTube channel lookup (mirrors YouTubeLookupTest.kt)

    private var ytNow: Date { ISO8601DateFormatter().date(from: "2026-12-04T17:33:00Z")! }
    private var denver: Calendar {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "America/Denver")!
        return c
    }

    private func channelPage(_ name: String) throws -> [YouTubeLookup.Broadcast] {
        YouTubeLookup.broadcasts(html: String(decoding: try fixture(name, "html"), as: UTF8.self))
    }

    private func ytGame(_ sport: Sport, _ away: School, _ date: String, _ status: GameStatus = .finished,
                        home: School = SampleData.carroll) -> Game {
        Game(id: "g", sport: sport,
             home: GameTeamSide(school: home, score: nil, record: nil, rank: nil),
             away: GameTeamSide(school: away, score: nil, record: nil, rank: nil),
             date: ISO8601DateFormatter().date(from: date)!, status: status, period: nil, venue: nil,
             videoURL: URL(string: "https://www.youtube.com/@carrollathletics"), hlsURL: nil,
             statsURL: nil, isConference: true)
    }

    private func ytPick(_ game: Game) throws -> String? {
        YouTubeLookup.pick(for: game, from: try channelPage("youtube-streams-desktop"), now: ytNow, calendar: denver)?.id
    }

    func testReadsYouTubeChannelLinks() {
        XCTAssertEqual(YouTubeLookup.channelURL(URL(string: "https://www.youtube.com/@MontanaTechAthletics/streams"))?.absoluteString,
                       "https://www.youtube.com/@MontanaTechAthletics")
        XCTAssertEqual(YouTubeLookup.channelURL(URL(string: "https://www.youtube.com/channel/UC1MDZ7BltjEDkko7JuSl1bA"))?.absoluteString,
                       "https://www.youtube.com/channel/UC1MDZ7BltjEDkko7JuSl1bA")
        XCTAssertEqual(YouTubeLookup.channelURL(URL(string: "http://youtube.com/user/montanatechathletics"))?.absoluteString,
                       "https://www.youtube.com/user/montanatechathletics")
        XCTAssertNil(YouTubeLookup.channelURL(URL(string: "https://www.youtube.com/watch?v=ws776fOZc00")))
        XCTAssertNil(YouTubeLookup.channelURL(URL(string: "https://www.youtube.com/live/WWQHAbCIIy8")))
        XCTAssertNil(YouTubeLookup.channelURL(URL(string: "https://midcosportsplus.com/")))
    }

    func testReadsYouTubeChannelPages() throws {
        let desktop = try channelPage("youtube-streams-desktop")
        XCTAssertEqual(desktop.count, 8)
        XCTAssertTrue(desktop[0].live)
        XCTAssertEqual(desktop[1].scheduledDay, DateComponents(year: 2026, month: 12, day: 5))
        XCTAssertEqual(desktop[2].id, "ws776fOZc00")
        XCTAssertEqual(desktop[2].title, "Carroll Men's Basketball vs MSU-Northern")
        XCTAssertEqual(desktop[2].age, "Streamed 13h ago")

        let mobile = try channelPage("youtube-streams-mobile")
        XCTAssertEqual(mobile.map(\.id), ["up0Carr0001", "ws776fOZc00"])
        XCTAssertEqual(mobile[0].title, "Carroll Men's Basketball vs Montana Western & Senior Night")
        XCTAssertEqual(mobile[0].startTime, ISO8601DateFormatter().date(from: "2026-12-07T00:00:00Z"))
        XCTAssertEqual(mobile[1].age, "Streamed 13 hours ago")
    }

    func testPicksTheGamesYouTubeBroadcast() throws {
        // MSUN at Carroll, Dec 3: one stream carried the doubleheader.
        XCTAssertEqual(try ytPick(ytGame(.mensBasketball, SampleData.msuNorthern, "2026-12-04T02:30:00Z")), "ws776fOZc00")
        XCTAssertEqual(try ytPick(ytGame(.womensBasketball, SampleData.msuNorthern, "2026-12-04T00:30:00Z")), "ws776fOZc00")
        // Rocky at Carroll, Nov 21: separate men's and women's streams.
        XCTAssertEqual(try ytPick(ytGame(.mensBasketball, SampleData.rockyMountain, "2026-11-22T02:00:00Z")), "Hk0GsZXuQUc")
        XCTAssertEqual(try ytPick(ytGame(.womensBasketball, SampleData.rockyMountain, "2026-11-22T00:00:00Z")), "lx8t4_hqy3w")
        // Tournament game on a neutral floor, named by school only.
        XCTAssertEqual(try ytPick(ytGame(.mensBasketball, SampleData.collegeOfIdaho, "2026-11-30T20:00:00Z")), "Cd9sCvin-LE")
        // Scheduled for tomorrow.
        XCTAssertEqual(try ytPick(ytGame(.womensBasketball, SampleData.montanaTech, "2026-12-06T00:30:00Z", .upcoming)), "sch0Carr001")
        XCTAssertEqual(try ytPick(ytGame(.volleyball, SampleData.bismarckState, "2026-11-05T01:00:00Z")), "yl8W8I3H0sQ")
    }

    func testSkipsYouTubeBroadcastsOfOtherGames() throws {
        XCTAssertNil(try ytPick(ytGame(.mensBasketball, SampleData.msuNorthern, "2025-12-04T02:30:00Z")))
        XCTAssertNil(try ytPick(ytGame(.mensBasketball, SampleData.montanaWestern, "2026-12-04T02:30:00Z")))
        XCTAssertNil(try ytPick(ytGame(.football, SampleData.rockyMountain, "2026-11-22T02:00:00Z")))
    }

    func testLiveGameTakesTheChannelsLiveStream() throws {
        XCTAssertEqual(try ytPick(ytGame(.volleyball, SampleData.providence, "2026-12-04T17:00:00Z", .live)), "lv0Saints01")
        let liveOnly = Array(try channelPage("youtube-streams-desktop").prefix(1))
        XCTAssertNil(YouTubeLookup.pick(for: ytGame(.volleyball, SampleData.providence, "2026-11-20T17:00:00Z"),
                                        from: liveOnly, now: ytNow, calendar: denver))
    }

    func testDoubleheaderStartsAtTheSecondGame() throws {
        // Carroll's 12/3 stream: women at 5 p.m. MT, then men at 7.
        let page = #""liveBroadcastDetails":{"isLiveNow":false,"startTimestamp":"2026-12-03T23:40:50+00:00","endTimestamp":"2026-12-04T04:07:57+00:00"}"#
        let start = try XCTUnwrap(YouTubeLookup.streamStart(html: page))
        XCTAssertEqual(start, ISO8601DateFormatter().date(from: "2026-12-03T23:40:50Z"))
        // Men's tip is 2:19:10 in; start a minute before.
        XCTAssertEqual(YouTubeLookup.offset(streamStart: start, gameStart: ISO8601DateFormatter().date(from: "2026-12-04T02:00:00Z")!), 8290)
        // The women's game opened the stream: play from the top.
        XCTAssertNil(YouTubeLookup.offset(streamStart: start, gameStart: ISO8601DateFormatter().date(from: "2026-12-04T00:00:00Z")!))
        // Still on the air: no start time to jump from.
        XCTAssertNil(YouTubeLookup.streamStart(html: #""liveBroadcastDetails":{"isLiveNow":true,"startTimestamp":"2026-12-03T23:40:50+00:00"}"#))
    }

}
