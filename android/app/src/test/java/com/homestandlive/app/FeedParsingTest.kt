package com.homestandlive.app

import com.homestandlive.app.data.BoxscoreParser
import com.homestandlive.app.data.CascadeSample
import com.homestandlive.app.data.FCSportsAPI
import com.homestandlive.app.data.FeedGame
import com.homestandlive.app.data.FeedMapper
import com.homestandlive.app.data.FeedParser
import com.homestandlive.app.data.LiveStatsParser
import com.homestandlive.app.data.parseJson
import com.homestandlive.app.data.PrestoCalendar
import com.homestandlive.app.data.RSSParser
import com.homestandlive.app.data.SampleData
import com.homestandlive.app.data.SchoolDirectory
import com.homestandlive.app.data.SidearmLiveStats
import com.homestandlive.app.data.StandingsParser
import com.homestandlive.app.data.StreamMap
import com.homestandlive.app.model.Conference
import com.homestandlive.app.model.Conferences
import com.homestandlive.app.model.Edition
import com.homestandlive.app.model.FeedPlatform
import com.homestandlive.app.model.StandingsTable
import com.homestandlive.app.model.Doubleheader
import com.homestandlive.app.model.Game
import com.homestandlive.app.model.GameStatus
import com.homestandlive.app.model.GameTeamSide
import com.homestandlive.app.model.School
import com.homestandlive.app.model.Sport
import com.homestandlive.app.model.StatLine
import com.homestandlive.app.model.Spotlight
import com.homestandlive.app.ui.youTubeVideoID
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import java.time.Instant
import java.time.ZoneId

/** Same captured responses (Tests/Fixtures) and the same expectations as the
 *  Apple tests in Tests/FeedParsingTests.swift. */
class FeedParsingTest {
    private val fixtureNow = Instant.parse("2026-12-01T20:00:00Z")

    private fun fixture(name: String): String =
        requireNotNull(javaClass.classLoader?.getResource(name)) { "missing fixture $name" }.readText()

    private fun feed() = FeedParser.parse(fixture("calendar-allsports.json"))
    private fun mapped() = FeedMapper.mapCatalog(feed(), SampleData.schools, fixtureNow)

    @Test fun calendarFixtureParses() {
        val rows = feed()
        assertTrue(rows.size > 40)
        assertTrue(rows.any { it.sportShortname == "mbball" })
        assertTrue(rows.any { it.sportShortname == "wbball" })
    }

    @Test fun mappingDeduplicatesConferencePairs() {
        val keys = mutableSetOf<String>()
        for (g in mapped().games) {
            val pair = listOf(g.home.school.id, g.away.school.id).sorted().joinToString("+")
            assertTrue("duplicate ${g.longTitle}", keys.add("${g.sport}|${g.date.epochSecond}|$pair"))
        }
    }

    @Test fun knownFinalScoresAndOrientation() {
        val games = mapped().games
        val mayville = games.first { it.sport == Sport.MENS_BASKETBALL && it.home.school.id == "msu" && it.away.school.id == "vcsu" }
        assertEquals(GameStatus.FINISHED, mayville.status)
        assertEquals(82, mayville.home.score)
        assertEquals(61, mayville.away.score)
        assertTrue(mayville.isConference)
        val western = games.first { it.sport == Sport.MENS_BASKETBALL && it.home.school.id == "umw" && it.away.school.id == "mtech" }
        assertEquals(71, western.home.score)
        assertEquals(99, western.away.score)
    }

    @Test fun upcomingGamesHaveNoScores() {
        val upcoming = mapped().games.filter { it.status == GameStatus.UPCOMING }
        assertTrue(upcoming.isNotEmpty())
        for (g in upcoming) {
            assertNull(g.home.score)
            assertNull(g.away.score)
            assertTrue(g.date.isAfter(fixtureNow))
        }
    }

    @Test fun schoolsEnrichedWithColorsAndLogos() {
        val tech = mapped().schools.first { it.id == "mtech" }
        assertEquals("215530", tech.colorHex.lowercase())
        assertNotNull(tech.logoPath)
    }

    @Test fun videoAndStatsLinksSurvive() {
        val games = mapped().games
        assertTrue(games.any { it.videoURL != null })
        assertTrue(games.any { it.status == GameStatus.FINISHED && it.statsURL?.contains("boxscore") == true })
    }

    @Test fun postseasonFlagFromFeed() {
        val playoffs = mapped().games.filter { it.isPostseason }
        assertEquals(4, playoffs.size)
        playoffs.forEach {
            assertEquals(Sport.FOOTBALL, it.sport)
            assertEquals("NAIA Football Championship Series", it.postseason)
        }
    }

    @Test fun playoffFootballLeadsHome() {
        val games = mapped().games
        val hero = Spotlight.featured(games, fixtureNow)!!
        assertEquals(Sport.FOOTBALL, hero.sport)
        assertTrue(hero.isPostseason)
        assertEquals("cofi", hero.home.school.id)
        assertEquals(listOf("NAIA Football Championship Series"), Spotlight.postseasonEvents(games, fixtureNow).map { it.name })
        assertEquals(Sport.FOOTBALL, Spotlight.sportOrder(games, fixtureNow).first())
    }

    @Test fun standingsParserReadsRealTable() {
        val table = StandingsParser.parse(fixture("standings-mbball.html"), Sport.MENS_BASKETBALL, SampleData.schools)!!
        assertEquals("2026-27", table.season)
        assertTrue(table.rows.size >= 8)
        val tech = table.rows.first { it.school.id == "mtech" }
        assertEquals("1-0", tech.conferenceRecord)
        assertEquals("7-0", tech.overallRecord)
        assertEquals(6, tech.rank)
    }

    @Test fun boxScore() {
        val box = BoxscoreParser.parse(fixture("boxscore-wbball.html"))!!
        assertEquals(listOf("Valley City State", "Mayville State"), box.teams.map { it.name })
        assertEquals("25-59", box.team("Valley City State")!!.values["FG"])
        assertNull(box.team("Valley City State")!!.values["MIN"])
        assertEquals("36", box.team("Mayville State")!!.values["REB"])
        assertEquals("Liz Lukken — 23 PTS, 3 REB", box.teams[0].topScorer)
        assertEquals(listOf("1", "2", "3", "4"), box.periodHeaders)
        assertEquals(listOf("9", "23", "16", "21"), box.lineRows[0].periods)
        assertEquals("69", box.lineRows[0].total)
        val points = box.statLines("Valley City State", "Mayville State").first { it.label == "Points" }
        assertEquals("69", points.away)
        assertEquals("58", points.home)

        // Players tab: 13 players (the "TM Team" row isn't one), starters first.
        val vcsu = box.team("Valley City State")!!
        assertEquals(13, vcsu.players.size)
        assertEquals(5, vcsu.players.count { it.starter })
        val liz = vcsu.players[0]
        assertEquals("11", liz.number)
        assertEquals("Liz Lukken", liz.name)
        assertEquals("23", liz.values["PTS"])
        assertEquals("34", liz.values["MIN"])
        assertEquals("7-11", liz.values["FG"])
        assertFalse(vcsu.players.any { it.name == "Team" })
        assertEquals(listOf("MIN", "PTS", "REB", "A", "FG", "3PT", "FT"), vcsu.playerColumns.take(7))
        assertFalse("GS" in vcsu.playerLabels)
        assertTrue(box.team("Mayville State")!!.players.isNotEmpty())
    }

    @Test fun boxScorePairsTeamsByPageOrderWhenNamesDiffer() {
        val box = BoxscoreParser.parse(fixture("boxscore-wbball.html"))!!
        // Schedule names the page doesn't use: visitor first, as printed.
        val (away, home) = box.pair("VCSU", "MSU")!!
        assertEquals("Valley City State", away.name)
        assertEquals("Mayville State", home.name)
        // One name matches the home side: the other team is the visitor.
        val (a2, h2) = box.pair("Vikings", "Valley City State")!!
        assertEquals("Mayville State", a2.name)
        assertEquals("Valley City State", h2.name)
        assertEquals("69", box.statLines("VCSU", "MSU").first { it.label == "Points" }.away)
    }

    @Test fun parsesPrestoSportsBoxScore() {
        val box = BoxscoreParser.parse(fixture("presto-boxscore-mbkb.html"))!!
        assertEquals(listOf("1", "2"), box.periodHeaders)
        assertEquals(listOf("Lawrence Tech", "Cleary (MI)"), box.lineRows.map { it.name })
        assertEquals(listOf("45", "40"), box.lineRows[0].periods)
        assertEquals("68", box.lineRows[1].total)

        // Each team once, though the page prints every table twice.
        assertEquals(listOf("Lawrence Tech", "Cleary (MI)"), box.teams.map { it.name })
        val ltu = box.teams[0]
        assertEquals(12, ltu.players.size)
        assertEquals(5, ltu.players.count { it.starter })
        assertEquals(13, box.teams[1].players.size)
        val lake = ltu.players[0]
        assertEquals("3", lake.number)
        assertEquals("Lake McIntosh", lake.name)
        assertTrue(lake.starter)
        assertEquals("2-11", lake.values["FG"])
        assertEquals("1-7", lake.values["ORB-DRB"])
        assertEquals("6", lake.values["A"])
        assertEquals("5", lake.values["PTS"])
        assertFalse(ltu.players.any { it.name == "Team" })
        assertFalse(ltu.players.last().starter)
        // Same columns as a SIDEARM box score.
        assertEquals(listOf("MIN", "PTS", "REB", "A", "FG", "3PT", "FT", "ORB-DRB"), ltu.playerColumns.take(8))
        assertEquals("Vuk Zarubica — 27 PTS, 8 REB", ltu.topScorer)

        // Team tab from the totals rows.
        assertEquals("36-71", ltu.values["FG"])
        assertNull(ltu.values["MIN"])
        val lines = box.statLines("Lawrence Tech University", "Cleary")
        assertEquals(listOf("Field Goals", "3-Pointers", "Free Throws", "Off-Def Rebounds", "Rebounds", "Assists"),
            lines.take(6).map { it.label })
        assertEquals("85", lines.first { it.label == "Points" }.away)
        assertEquals("68", lines.first { it.label == "Points" }.home)
    }

    @Test fun parsesPrestoFootballBoxScore() {
        val box = BoxscoreParser.parse(fixture("presto-boxscore-fball.html"))!!
        assertEquals(listOf("1", "2", "3", "4"), box.periodHeaders)
        assertEquals(listOf("Dordt (IA)", "Northwestern"), box.lineRows.map { it.name })
        assertEquals("66", box.lineRows[0].total)
        val dordt = box.teams[0]
        assertEquals(listOf("Passing", "Rushing", "Receiving", "Kicking", "Punting", "Kickoffs", "Kickoff Returns",
            "Punt Returns", "Interception Returns", "Defense"), dordt.playerGroups.map { it.title })
        val passing = dordt.playerGroups[0]
        assertEquals(listOf("C-A", "YDS", "LG", "TD", "INT"), passing.columns)
        assertEquals("Noah Strickfaden", passing.players[0].name)
        assertEquals("13-21", passing.players[0].values["C-A"])
        assertEquals("198", passing.players[0].values["YDS"])
        // The defense table names each team in a header row inside one table.
        val defense = dordt.playerGroups.last()
        assertEquals(33, defense.players.size)
        assertEquals("E3", defense.players[0].number)
        assertEquals("80", defense.totals["Total"])
        assertEquals(16, box.teams[1].playerGroups.first { it.title == "Defense" }.players.size)
        assertEquals(listOf("NO", "LOST"), box.teams[1].playerGroups.first { it.title == "Fumbles" }.labels)
        // Team tab from the page's team statistics table.
        val lines = box.statLines("Dordt", "Northwestern")
        assertEquals(StatLine("First Downs", "20", "25"), lines[0])
        assertEquals("37:10", lines.first { it.label == "Time of Possession" }.home)
    }

    @Test fun parsesPrestoVolleyballBoxScore() {
        val box = BoxscoreParser.parse(fixture("presto-boxscore-wvball.html"))!!
        assertEquals(listOf("1", "2", "3", "4", "5"), box.periodHeaders)
        assertEquals("3", box.lineRows[0].total)
        val nwc = box.teams[0].playerGroups.single()
        assertEquals("Players", nwc.title)
        assertEquals(11, nwc.players.size)
        assertEquals("01", nwc.players[0].number)
        assertEquals("Madi Nemmers", nwc.players[0].name)
        assertTrue(nwc.players[0].starter)
        assertEquals("56", nwc.players[1].values["A"])
        assertEquals("68", nwc.totals["K"])
        assertEquals(StatLine("Kills", "68", "56"), box.statLines("Northwestern", "Dordt")[0])
    }

    @Test fun parsesPrestoSoccerBoxScore() {
        val box = BoxscoreParser.parse(fixture("presto-boxscore-msoc.html"))!!
        assertEquals(listOf("Players", "Goalkeeping"), box.teams[0].playerGroups.map { it.title })
        assertEquals(18, box.teams[0].playerGroups[0].players.size)
        val keeper = box.teams[0].playerGroups[1].players.single()
        assertEquals("Edoardo Alessandrini (L, 10-4-3)", keeper.name)
        assertEquals("7", keeper.values["SV"])
        assertEquals(listOf(StatLine("Shots", "8", "12"), StatLine("Saves", "8", "6"),
            StatLine("Corner Kicks", "3", "2"), StatLine("Fouls", "11", "8")), box.statLines("Northwestern", "Dordt"))
    }

    @Test fun parsesPrestoBaseballBoxScore() {
        val box = BoxscoreParser.parse(fixture("presto-boxscore-bsb.html"))!!
        assertEquals((1..9).map { it.toString() }, box.periodHeaders)
        assertEquals("11", box.lineRows[0].total)
        val doane = box.teams[0]
        assertEquals(listOf("Batting", "Pitching"), doane.playerGroups.map { it.title })
        val roth = doane.playerGroups[0].players[0]
        assertEquals("2b", roth.number)
        assertEquals("Carter Roth", roth.name)
        assertEquals("2", roth.values["H"])
        assertEquals("Gabe Rodriguez (W, 8-1)", doane.playerGroups[1].players[0].name)
        assertEquals("5.1", doane.playerGroups[1].players[0].values["IP"])
        assertEquals(20, box.teams[1].playerGroups[0].players.size)
        // Batting totals, then the line score's errors.
        val lines = box.statLines("Doane", "Briar Cliff")
        assertEquals(StatLine("At Bats", "37", "33"), lines[0])
        assertEquals(StatLine("Hits", "11", "9"), lines.first { it.label == "Hits" })
        assertEquals(StatLine("Errors", "2", "1"), lines.last())
    }

    @Test fun liveStatsCarryOtherSportsPlayerGroups() {
        val json = """{"Players":{"Title":"Batting","Key":{"Uni":"Uni","Name":"Name","AB":"AB","H":"H"},
            "Values":[{"Uni":"7","Name":"JANE DOE","AB":"4","H":"2"},{"Uni":"","Name":"Team","AB":"30","H":"9"}]},
            "Pitching":{"Title":"Pitching","Key":{"Uni":"Uni","Name":"Name","IP":"IP"},"Values":[{"Uni":"21","Name":"Ann Lee","IP":"7.0"}]}}"""
        val groups = LiveStatsParser.playerGroups(parseJson(json))
        assertEquals(listOf("Batting", "Pitching"), groups.map { it.title })
        assertEquals(listOf("AB", "H"), groups[0].labels)
        assertEquals("Jane Doe", groups[0].players.single().name)
        assertEquals("2", groups[0].players.single().values["H"])
    }

    @Test fun boxScoreLinkSkipsChallengedHostsAndPicksBoxScores() {
        fun game(stats: String?, live: String?) = Game("g", Sport.MENS_BASKETBALL,
            GameTeamSide(SampleData.carroll), GameTeamSide(SampleData.montanaTech), fixtureNow, GameStatus.FINISHED,
            statsURL = stats, liveStatsURL = live)
        assertEquals("https://whac.net/sports/mbkb/2026-27/boxscores/20261121_1tas.xml",
            FCSportsAPI.boxScoreURL(game(null, "https://whac.net/sports/mbkb/2026-27/boxscores/20261121_1tas.xml")))
        assertEquals("https://frontier.fcsports.org/boxscore.aspx?id=1",
            FCSportsAPI.boxScoreURL(game("https://frontier.fcsports.org/boxscore.aspx?id=1",
                "http://naiastats.prestosports.com/sports/wbkb/2026-27/boxscores/20261203_jzlk.xml")))
        assertNull(FCSportsAPI.boxScoreURL(game(null, "http://naiastats.prestosports.com/sports/wbkb/2026-27/boxscores/20261203_jzlk.xml")))
        assertNull(FCSportsAPI.boxScoreURL(game(null, "https://gobattlinbears.com/sidearmstats/wbball/summary")))
    }

    @Test fun liveStatsCarryPlayerLines() {
        val live = LiveStatsParser.parse(fixture("sidearm-mbball-final.json"))!!
        val home = live.home
        assertTrue(home.players.isNotEmpty())
        val first = home.players[0]
        assertEquals("10", first.number)
        assertEquals("M. Jourdan", first.name)
        assertTrue(first.starter)
        assertEquals("1-6", first.values["FG"])
        assertEquals("2", first.values["PTS"])
        assertEquals("1-5", first.values["ORB-DRB"])
        assertEquals(listOf("MIN", "PTS", "REB", "A", "FG", "3PT", "FT"),
            live.boxScore("Away", "Home").teams[1].playerColumns.take(7))
        assertEquals(listOf("Away", "Home"), live.boxScore("Away", "Home").teams.map { it.name })
    }

    @Test fun streamMapAppliesSchoolAndGameOverrides() {
        val map = StreamMap.parse(
            """{"_readme":"x","schools":{"mtech":"https://s.example.com/tech.m3u8"},"games":{"fc-2":"https://s.example.com/special.m3u8"}}"""
        )!!
        fun game(id: String, home: School, away: School) =
            Game(id, Sport.MENS_BASKETBALL, GameTeamSide(home), GameTeamSide(away), fixtureNow, GameStatus.LIVE)
        val out = map.apply(listOf(
            game("fc-1", SampleData.montanaTech, SampleData.carroll),
            game("fc-2", SampleData.carroll, SampleData.montanaTech),
            game("fc-3", SampleData.carroll, SampleData.montanaTech),
        ))
        assertEquals("https://s.example.com/tech.m3u8", out[0].hlsURL)
        assertEquals("https://s.example.com/special.m3u8", out[1].hlsURL)
        assertNull(out[2].hlsURL)
    }

    private val georgetown = School("opp-georgetown", "Georgetown", "", "GEO", "FC681A", "FFFFFF")

    private fun rockyGame(home: School, away: School, day: String = "2026-11-29T19:30:00Z") =
        Game("fc-live", Sport.MENS_BASKETBALL, GameTeamSide(home), GameTeamSide(away), Instant.parse(day),
            GameStatus.LIVE, "In Progress", isConference = false,
            liveStatsURL = "https://gobattlinbears.com/sidearmstats/mbball/summary")

    @Test fun liveStatsFinalGame() {
        val live = LiveStatsParser.parse(fixture("sidearm-mbball-final.json"))!!
        assertTrue(live.hasStarted && live.isComplete && !live.isLive)
        assertEquals("Final", live.statusText)
        assertEquals("Rocky Mountain College", live.home.name)
        assertEquals(62, live.home.score)
        assertEquals(56, live.away.score)
        assertEquals(listOf("33", "29"), live.home.periodScores)
        assertEquals(listOf("1", "2"), live.periodHeaders)

        assertEquals("21-48", live.statLines.first { it.label == "Field Goals" }.away)
        assertEquals("Royce Robinson", live.home.leaders.first().player)
        assertEquals("2nd Half 0:07", live.recentPlays.first().time)
        assertEquals("56-62", live.recentPlays[2].score)
    }

    @Test fun liveStatsMatchingAndOrientation() {
        val live = LiveStatsParser.parse(fixture("sidearm-mbball-final.json"))!!
        assertEquals(62, LiveStatsParser.stats(live, rockyGame(SampleData.rockyMountain, georgetown))!!.home.score)
        val flipped = LiveStatsParser.stats(live, rockyGame(georgetown, SampleData.rockyMountain))!!
        assertEquals(56, flipped.home.score)
        assertEquals("62-56", flipped.recentPlays[2].score)
        assertNull(LiveStatsParser.stats(live, rockyGame(SampleData.rockyMountain, georgetown, "2026-12-05T02:00:00Z")))

        val inProgress = live.copy(isComplete = false, period = 2, clockSeconds = 522)
        assertEquals("8:42 · 2nd Half", inProgress.statusText)
        assertEquals("8:42 · 2OT", inProgress.copy(period = 4).statusText)
        assertEquals(GameStatus.LIVE, inProgress.apply(rockyGame(SampleData.rockyMountain, georgetown)).status)
    }

    @Test fun liveStatsPregameLeavesGameAlone() {
        val live = LiveStatsParser.parse(fixture("sidearm-football-pregame.json"))!!
        assertFalse(live.hasStarted)
        assertEquals("Pregame", live.statusText)
        val g = rockyGame(SampleData.montanaTech, georgetown)
        assertEquals(g, live.apply(g))
    }

    @Test fun sidearmLinksAndFolders() {
        val link = "https://www.umwbulldogs.com/sidearmstats/wbball/summary"
        assertTrue(SidearmLiveStats.isSidearmLink(link))
        assertEquals("wbball", SidearmLiveStats.sportFolder(link))
        assertEquals("umwbulldogs.com", SidearmLiveStats.host(link))
        assertFalse(SidearmLiveStats.isSidearmLink("https://naiastats.prestosports.com/sports/mbkb/2026-27/boxscores/x.xml"))
        assertEquals("rockymountain", SidearmLiveStats.folderName("""<script>window.livestats_foldername = "rockymountain";</script>"""))
        assertTrue(mapped().games.any { it.hasLiveStats })
    }

    @Test fun newsRSSParses() {
        val items = RSSParser.parse(fixture("news.rss"))
        assertTrue(items.isNotEmpty())
        assertTrue(items.any { it.link?.startsWith("http") == true })
    }

    @Test fun doubleheaderPairsWomenAndMen() {
        val zone = ZoneId.of("America/Denver")
        val w = Game("w", Sport.WOMENS_BASKETBALL, GameTeamSide(SampleData.montanaTech), GameTeamSide(SampleData.carroll),
            Instant.parse("2027-01-15T00:30:00Z"), GameStatus.UPCOMING)
        val m = w.copy(id = "m", sport = Sport.MENS_BASKETBALL, date = Instant.parse("2027-01-15T02:30:00Z"))
        assertEquals(listOf("w", "m"), Doubleheader.pair(m, listOf(m, w), zone)!!.map { it.id })
        val volleyball = w.copy(id = "v", sport = Sport.VOLLEYBALL)
        assertNull(Doubleheader.pair(volleyball, listOf(volleyball, m), zone))
        assertEquals(listOf(Sport.WOMENS_BASKETBALL, Sport.MENS_BASKETBALL),
            Doubleheader.pair(SampleData.liveGame, SampleData.allGames)!!.map { it.sport })
    }

    @Test fun sampleDataMembership() {
        val affiliates = SampleData.footballAffiliateIDs
        assertEquals(17, SampleData.schools.size)
        val hoops = setOf(Sport.MENS_BASKETBALL, Sport.WOMENS_BASKETBALL)
        for (g in SampleData.allGames.filter { it.sport in hoops }) {
            assertFalse(g.home.school.id in affiliates || g.away.school.id in affiliates)
        }
        val fb = SampleData.footballStandings
        assertTrue(affiliates.all { id -> fb.rows.any { it.school.id == id } })
        assertEquals(7, fb.rows.count { it.division == "West" })
        assertEquals(7, fb.rows.count { it.division == "East" })
    }

    @Test fun youTubeIDs() {
        assertEquals("dQw4w9WgXcQ", youTubeVideoID("https://www.youtube.com/watch?v=dQw4w9WgXcQ"))
        assertEquals("dQw4w9WgXcQ", youTubeVideoID("https://youtu.be/dQw4w9WgXcQ"))
        assertEquals("dQw4w9WgXcQ", youTubeVideoID("https://www.youtube.com/live/dQw4w9WgXcQ?si=x"))
        assertNull(youTubeVideoID("https://www.youtube.com/@MontanaTechAthletics/streams"))
    }

    // MARK: - Cascade Conference (cascadeconference.org)

    private fun cascade() = FeedMapper.mapCatalog(
        FeedParser.parse(fixture("cascade-calendar.json")), CascadeSample.schools,
        Instant.parse("2026-12-03T20:00:00Z"), Conferences.cascade,
    )

    @Test fun cascadeCalendarMapsEveryMemberAndSport() {
        val mapped = cascade()
        val ids = mapped.games.flatMap { listOf(it.home.school.id, it.away.school.id) }.toSet()
        for (member in Conferences.cascade.fullMembers) assertTrue("missing $member", member in ids)
        assertFalse(ids.any { it.startsWith("cascade-") })
        val sports = mapped.games.map { it.sport }.toSet()
        assertTrue(sports.containsAll(listOf(Sport.MENS_BASKETBALL, Sport.WOMENS_BASKETBALL, Sport.VOLLEYBALL, Sport.MENS_SOCCER, Sport.WOMENS_SOCCER)))
    }

    @Test fun cascadeFinalScoreAndHostLinks() {
        val games = cascade().games
        val g = games.first { it.sport == Sport.VOLLEYBALL && it.home.school.id == "tesc" && it.away.school.id == "nu" }
        assertEquals(GameStatus.FINISHED, g.status)
        assertEquals(0, g.home.score)
        assertEquals(3, g.away.score)
        val box = games.mapNotNull { it.statsURL }.filter { "boxscore" in it }
        assertTrue(box.isNotEmpty())
        assertTrue(box.none { "fcsports.org" in it })
    }

    @Test fun cascadePostseasonNamesSaySport() {
        val names = cascade().games.mapNotNull { it.postseason }.toSet()
        assertTrue(names.toString(), "NAIA Volleyball Championships" in names)
        assertTrue(names.toString(), "Women's Soccer Championships Presented by U.S. Bank" in names)
        assertTrue(names.toString(), "CCC Volleyball Tournament sponsored by US Bank" in names)
        assertEquals("Men's Soccer · Postseason", FeedMapper.withSport("Postseason", Sport.MENS_SOCCER))
    }

    @Test fun cascadeStandingsStripClinchMarks() {
        val vb = StandingsParser.parse(fixture("standings-cascade-wvball.html"), Sport.VOLLEYBALL, CascadeSample.schools)!!
        assertEquals(11, vb.rows.size)
        val cofi = vb.rows.first { it.school.id == "cofi" }
        assertEquals("College of Idaho", cofi.school.name)
        assertEquals("18-2", cofi.conferenceRecord)
        assertEquals("26-3", cofi.overallRecord)
        assertTrue(cofi.clinched)
        assertTrue(vb.rows.first { it.school.id == "eou" }.clinched)
        assertFalse(vb.rows.first { it.school.id == "corban" }.clinched)

        val msoc = StandingsParser.parse(fixture("standings-cascade-msoc.html"), Sport.MENS_SOCCER, CascadeSample.schools)!!
        val rocky = msoc.rows.first()
        assertEquals("rocky", rocky.school.id)
        assertEquals("11-0-1", rocky.conferenceRecord)
        assertTrue(rocky.clinched)
    }

    @Test fun conferencesAreDistinct() {
        assertEquals(Conferences.all.size, Conferences.all.map { it.id }.toSet().size)
        assertEquals(Conferences.cascade, Conferences.byId("cascade"))
        assertNull(Conferences.byId("nope"))
        for (c in Conferences.all) assertTrue(c.affiliates.keys.none { it in c.fullMembers })
    }

    // MARK: Every sport on both sites

    @Test fun everySportOnBothSitesMaps() {
        val frontier = listOf("football", "mbball", "wbball", "wvball", "baseball", "softball",
            "mcross", "wcross", "mgolf", "wgolf", "mitrack", "witrack", "mtrack", "wtrack")
        val cascade = listOf("baseball", "mbball", "wbball", "wvball", "wbvball", "msoc", "wsoc", "softball",
            "cross", "track", "mgolf", "wgolf", "wrestling", "wwr")
        for (path in frontier + cascade) assertNotNull(path, FeedMapper.sport(path))
        assertEquals(Sport.WRESTLING, FeedMapper.sport("wrestling"))
        assertEquals(Sport.WOMENS_WRESTLING, FeedMapper.sport("wwr"))
        assertEquals(Sport.BEACH_VOLLEYBALL, FeedMapper.sport("wbvball"))
        assertEquals(Sport.entries.size, Sport.entries.map { it.calendarPath }.toSet().size)
        for (c in Conferences.all) for (s in c.standingsSports) assertNotNull(s.calendarPath)
    }

    @Test fun meetPlacings() {
        assertEquals("3rd of 11 Teams", FeedMapper.placing("3rd of 11 Teams"))
        assertEquals("4th/9", FeedMapper.placing("4th/9"))
        assertEquals("T6 of 8", FeedMapper.placing("T6 of 8"))
        assertEquals("Women: 5th / Men: 7th", FeedMapper.placing("Women: 5th / Men: 7th "))
        assertEquals("No Team Score", FeedMapper.placing("No Team Score"))
        assertNull(FeedMapper.placing("7:20 p.m."))
        assertNull(FeedMapper.placing("TBA"))
        assertNull(FeedMapper.placing("All Day"))
        assertNull(FeedMapper.placing(null))
    }

    @Test fun meetsGroupIntoOneCardPerEvent() {
        val feed = FeedParser.parse(fixture("calendar-meets.json"))
        assertEquals(10, feed.size)
        val games = FeedMapper.mapCatalog(feed, SampleData.schools, fixtureNow, Conferences.frontier).games
        assertEquals(6, games.size)
        assertTrue(games.all { it.isMeet })

        val mxc = games.first { it.sport == Sport.MENS_CROSS_COUNTRY }
        assertEquals("MSU Bobcat Twilight", mxc.meet)
        assertEquals("MSU Bobcat Twilight", mxc.title)
        assertEquals(GameStatus.FINISHED, mxc.status)
        assertEquals(listOf("rocky", "mtech", "umw"), mxc.entries.map { it.school.id })
        assertEquals("3rd of 11 Teams", mxc.entries.first().result)
        assertTrue(mxc.statsURL!!.contains("competitivetiming.com"))
        assertFalse(mxc.allDay)
        assertTrue(mxc.involves("umw"))

        val wxc = games.first { it.sport == Sport.WOMENS_CROSS_COUNTRY }
        assertEquals("mtech", wxc.entries.first().school.id)
        assertNull(wxc.entries.first { it.school.id == "umw" }.result) // "7:20 p.m." is a time, not a finish

        val golf = games.first { it.sport == Sport.WOMENS_GOLF }
        assertEquals("NDGA Fall Invite Round 1", golf.meet)
        assertEquals(GameStatus.FINISHED, golf.status)
        assertEquals("3rd of 5", golf.entries.single().result)

        val track = games.first { it.sport == Sport.MENS_INDOOR_TRACK }
        assertEquals("Mike Thorson Open", track.meet)
        assertEquals(GameStatus.UPCOMING, track.status)
        assertTrue(track.allDay)
        assertEquals("vcsu", track.entries.single().school.id)
        assertEquals(4, track.date.atZone(Conferences.frontier.timeZone).dayOfMonth)

        // A regular-season meet never outranks a conference game at the same time.
        val game = SampleData.allGames.first { it.status == GameStatus.UPCOMING && !it.isMeet }
        val before = game.date.minusSeconds(3600)
        val meetThen = track.copy(date = game.date)
        assertTrue(Spotlight.score(game, before)!! > Spotlight.score(meetThen, before)!!)
    }

    @Test fun cascadeBeachVolleyballStandings() {
        val t = StandingsParser.parse(fixture("standings-cascade-wbvball.html"), Sport.BEACH_VOLLEYBALL, CascadeSample.schools)!!
        assertEquals(6, t.rows.size)
        assertEquals("sou", t.rows.first().school.id)
        assertEquals("14-1", t.rows.first().conferenceRecord)
        assertEquals("24-3", t.rows.first().overallRecord)
        assertTrue(t.rows.first().clinched)
        assertFalse(t.rows.first { it.school.id == "corban" }.clinched)
        assertEquals("0-15", t.rows.first { it.school.id == "simpson" }.conferenceRecord)
        assertTrue(Sport.BEACH_VOLLEYBALL in Conferences.cascade.standingsSports)
        assertEquals(setOf(Sport.BEACH_VOLLEYBALL), Conferences.cascade.affiliates["simpson"])
    }

    @Test fun rssGuessesNewSports() {
        assertEquals(Sport.WRESTLING, RSSParser.guessSport("Raiders Win Clackamas Open Wrestling Title"))
        assertEquals(Sport.WOMENS_WRESTLING, RSSParser.guessSport("Women's Wrestling Ranked No. 1"))
        assertEquals(Sport.BEACH_VOLLEYBALL, RSSParser.guessSport("Corban Beach Volleyball Schedule Released"))
        assertEquals(Sport.VOLLEYBALL, RSSParser.guessSport("Volleyball Falls in Five"))
        assertEquals(Sport.WOMENS_CROSS_COUNTRY, RSSParser.guessSport("Women's Cross Country Fourth at Regional"))
        assertEquals(Sport.CROSS_COUNTRY, RSSParser.guessSport("Cross Country Teams Head to Nationals"))
    }

    // MARK: - All-NAIA conferences (tools/naia/data.mjs)

    @Test fun everyConferenceIsComplete() {
        assertEquals(Conferences.all.map { it.id }, Edition.conferences.map { it.id })
        assertTrue(Edition.picksConference)
        assertEquals("frontier", Edition.conference(null).id)
        assertEquals(20, Conferences.all.size)
        val wheel = Conferences.all.map { it.shortName }
        assertEquals(wheel.sortedWith(String.CASE_INSENSITIVE_ORDER), wheel)
        val names = mutableMapOf<String, String>()
        for (c in Conferences.all) {
            val schools = SampleData.forConference(c).schools
            val ids = schools.map { it.id }.toSet()
            assertEquals("${c.id}: a school twice", schools.size, ids.size)
            assertTrue(c.id, c.affiliates.keys.none { it in c.fullMembers })
            for (id in c.fullMembers + c.affiliates.keys + c.schoolIDs.values + c.schoolNames.values) {
                assertTrue("${c.id}: no school $id", id in ids)
            }
            for (sport in c.standingsSports) assertNotNull("${c.id} $sport", c.standingsPath(sport))
            assertTrue(c.id, c.id.all { it in 'a'..'z' }) // relay route
            // A school in two conferences is one school, so favorites follow it.
            for (school in schools) assertEquals(school.id, names.getOrPut(school.id) { school.name }, school.name)
        }
    }

    @Test fun naiaSportShortnames() {
        val expected = mapOf(
            "fb" to Sport.FOOTBALL, "wbb" to Sport.WOMENS_BASKETBALL, "vball" to Sport.VOLLEYBALL, "wvb" to Sport.VOLLEYBALL,
            "beachvolleyball" to Sport.BEACH_VOLLEYBALL, "mwres" to Sport.WRESTLING, "MWRES" to Sport.WRESTLING,
            "mwrestling" to Sport.WRESTLING, "wwrestling" to Sport.WOMENS_WRESTLING, "wwrest" to Sport.WOMENS_WRESTLING,
            "mitrackfield" to Sport.MENS_INDOOR_TRACK, "witrackfield" to Sport.WOMENS_INDOOR_TRACK,
        )
        for ((path, sport) in expected) assertEquals(path, sport, FeedMapper.sport(path))
        assertNull(FeedMapper.sport("mswim"))
        assertNull(FeedMapper.sport(null))
        assertEquals("wbb", Conferences.riverstates.standingsPath(Sport.WOMENS_BASKETBALL))
        assertEquals("fb", Conferences.sun.standingsPath(Sport.FOOTBALL))
        assertEquals("football", Conferences.kcac.standingsPath(Sport.FOOTBALL))
        assertEquals("webber", Conferences.sun.schoolId("webber INT'L"))
    }

    private fun naiaStandings(name: String, sport: Sport, c: Conference): StandingsTable {
        val table = StandingsParser.parse(fixture(name), sport, SampleData.forConference(c).schools, c)!!
        assertFalse("$name: a school not matched", table.rows.any { it.school.id.startsWith("st-") })
        return table
    }

    @Test fun gsacStandingsLinkedNamesAndMarks() {
        // Logo, then the linked name, then "-- xyz" marks and a "[#7]" rank.
        val t = naiaStandings("standings-gsac-wsoc.html", Sport.WOMENS_SOCCER, Conferences.gsac)
        assertEquals(10, t.rows.size)
        val erau = t.rows[0]
        assertEquals("erau", erau.school.id)
        assertEquals(7, erau.rank)
        assertTrue(erau.clinched)
        assertEquals("12-0-1", erau.conferenceRecord)
        assertEquals("16-0-3", erau.overallRecord)
        assertFalse(t.rows.first { it.school.id == "soka" }.clinched)
    }

    @Test fun soonerStandingsCapitalMarksAndPercentColumns() {
        // "Texas Wesleyan X Y"; columns School | SAC | % | Overall | %.
        val t = naiaStandings("standings-sooner-baseball.html", Sport.BASEBALL, Conferences.sooner)
        val tw = t.rows.first()
        assertEquals("txwes", tw.school.id)
        assertTrue(tw.clinched)
        assertEquals("22-5", tw.conferenceRecord)
        assertEquals("43-12", tw.overallRecord)
        val macu = t.rows.first { it.school.id == "macu" }
        assertFalse(macu.clinched)
        assertEquals("43-15", macu.overallRecord)
    }

    @Test fun ssacSoccerStandingsHaveNoOverallColumn() {
        // Columns School | CPts | Conf.
        val t = naiaStandings("standings-ssac-msoc.html", Sport.MENS_SOCCER, Conferences.ssac)
        val first = t.rows.first()
        assertEquals("faulkner", first.school.id)
        assertEquals("10-1", first.conferenceRecord)
        assertEquals("—", first.overallRecord)
        assertEquals(2 to null, StandingsParser.recordColumns(listOf("school", "cpts", "conf")))
        assertEquals(1 to 3, StandingsParser.recordColumns(listOf("school", "sac", "%", "overall", "%")))
        assertEquals(1 to 2, StandingsParser.recordColumns(listOf("school", "sun", "ovr")))
        assertEquals(1 to 2, StandingsParser.recordColumns(emptyList()))
    }

    @Test fun riverStatesAndSunStandingsUseTheSitesOwnNames() {
        val rs = naiaStandings("standings-riverstates-wbb.html", Sport.WOMENS_BASKETBALL, Conferences.riverstates)
        assertEquals(Conferences.riverstates.fullMembers, rs.rows.map { it.school.id }.toSet())
        assertEquals("riogrande", rs.rows.first().school.id)
        val sun = naiaStandings("standings-sun-beachvolleyball.html", Sport.BEACH_VOLLEYBALL, Conferences.sun)
        assertTrue(sun.rows.map { it.school.id }.toSet()
            .containsAll(listOf("mobile", "loyolano", "brenau", "truett", "spartanburg", "williamcarey", "ncf")))
        assertEquals("ncf", sun.rows.first().school.id)
    }

    @Test fun sunAndRiverStatesCalendarsMapTheirOwnSportCodes() {
        // Before the Nov 28 football playoff, which the feed never scored.
        val now = Instant.parse("2026-11-27T20:00:00Z")
        val sun = FeedMapper.mapCatalog(FeedParser.parse(fixture("sun-calendar.json")),
            SampleData.forConference(Conferences.sun).schools, now, Conferences.sun)
        assertTrue(sun.games.map { it.sport }.toSet()
            .containsAll(listOf(Sport.FOOTBALL, Sport.VOLLEYBALL, Sport.MENS_BASKETBALL, Sport.WOMENS_BASKETBALL)))
        assertFalse(sun.schools.any { it.id.startsWith("sun-") })
        // St. Thomas and Southeastern meet at the NAIA volleyball championships.
        assertEquals(1, sun.games.count { it.sport == Sport.VOLLEYBALL && it.involves("stthomasfl") && it.involves("southeastern") })

        val rs = FeedMapper.mapCatalog(FeedParser.parse(fixture("riverstates-calendar.json")),
            SampleData.forConference(Conferences.riverstates).schools, now, Conferences.riverstates)
        assertTrue(rs.games.any { it.sport == Sport.WOMENS_BASKETBALL })
        assertTrue(rs.games.any { it.sport == Sport.VOLLEYBALL })
        assertFalse(rs.schools.any { it.id.startsWith("riverstates-") })
    }

    // MARK: PrestoSports (iCalendar feeds); same cases as the iOS tests.

    private data class Presto(val rows: List<FeedGame>, val ids: Map<String, Int>, val now: Instant)

    private fun presto(name: String, c: Conference, now: String): Presto {
        val date = Instant.parse(now)
        val rows = PrestoCalendar.feedGames(fixture(name), c, SampleData.forConference(c).schools, date)
        return Presto(rows, c.schoolIDs.entries.associate { it.value to it.key }, date)
    }

    @Test fun prestoConferencesAreComplete() {
        val presto = Conferences.all.filter { it.platform == FeedPlatform.PRESTO }
        assertEquals(
            listOf("aac", "amc", "calpac", "ccac", "continental", "crossroads", "gpac", "hbcuac", "heart", "redriver", "whac"),
            presto.map { it.id }.sorted(),
        )
        for (c in presto) {
            assertTrue(c.id, c.prestoSports.isNotEmpty())
            assertTrue(c.id, c.prestoSports.all { PrestoCalendar.code(it) != null })
            assertTrue(c.id, c.standingsSports.isEmpty())
            assertEquals(c.id, c.fullMembers + c.affiliates.keys, c.schoolIDs.values.toSet())
            assertEquals("https://${c.host}/landing/headlines-featured?feed=rss_2.0", c.newsURL)
        }
        assertEquals("https://fcsports.org/rss.aspx", Conferences.frontier.newsURL)
        assertEquals("https://whac.net/sports/mbkb/2026-27/schedule?print=ical",
            PrestoCalendar.url(Sport.MENS_BASKETBALL, Conferences.whac, Instant.parse("2026-12-04T15:00:00Z")))
        assertEquals("2026-27", PrestoCalendar.season(Instant.parse("2027-03-01T12:00:00Z"), ZoneId.of("America/Chicago")))
        assertNull(PrestoCalendar.code(Sport.MENS_GOLF))
        // Same game id on Android and iOS (the iOS test checks the same numbers).
        assertEquals(2_110_990_980, PrestoCalendar.stableId("licpyd8473rfgtvf@prestosports.com"))
        assertEquals(431_181_865, PrestoCalendar.stableId("1tasc4kw78zj052g@prestosports.com"))
    }

    @Test fun prestoWHACBasketball() {
        val c = Conferences.whac
        val (rows, ids, now) = presto("presto-whac-mbkb.ics", c, "2026-11-19T00:00:00Z")
        assertEquals(6, rows.size)

        // A date-only game away at a non-member.
        val tba = rows[0]
        assertEquals(ids["umd"], tba.school?.id)
        assertEquals("A", tba.locationIndicator)
        assertNull(tba.opponent?.id)
        assertEquals("Cleveland State University", tba.opponent?.title)
        assertEquals(true, tba.allDay)
        assertNull(tba.dateUTC)
        assertEquals("2026-11-06T00:00:00", tba.date)
        assertEquals("Wolstein Center (Cleveland, Ohio)", tba.location)
        assertEquals(Sport.MENS_BASKETBALL.calendarPath, tba.sportShortname)

        // A member at home: its score is the second one.
        val home = rows[1]
        assertEquals(2_110_990_980, home.id)
        assertEquals(ids["rochesterchristian"], home.school?.id)
        assertEquals("H", home.locationIndicator)
        assertEquals(79, home.teamScore)
        assertEquals(94, home.opponentScore)
        assertEquals("Spring Arbor (MI)", home.opponent?.title)
        assertEquals("2026-11-06T17:30:00", home.dateUTC)
        assertEquals("2026-11-06T12:30:00", home.date)
        assertEquals("Chick-Fil-A of Auburn Hills Homecoming Classic / Garth Pleasant Arena / Rochester Hills, MI", home.location)
        assertEquals("/links/mrf4d2", home.boxscoreURL)
        assertEquals("R", home.type)
        assertEquals(false, home.isConference)

        // Neutral site, the event's own location.
        assertEquals(ids["madonna"], rows[2].school?.id)
        assertEquals("N", rows[2].locationIndicator)
        assertEquals(79, rows[2].teamScore)
        assertEquals("Bernie Holowicki Classic", rows[2].location)

        // Away win in overtime; "Final - OT" isn't part of the venue.
        assertEquals(ids["cleary"], rows[3].school?.id)
        assertEquals("A", rows[3].locationIndicator)
        assertEquals(100, rows[3].teamScore)
        assertEquals("Gunden Gymnasium | Goshen, IN", rows[3].location)

        // Two members: one row, a conference game. Entities decoded.
        assertEquals(true, rows[4].isConference)
        assertEquals(ids["ltu"], rows[4].opponent?.id)
        assertEquals("Sturrus Sports & Fitness Center (Grand Rapids, Mich.)", rows[5].location)

        val mapped = FeedMapper.mapCatalog(rows, SampleData.forConference(c).schools, now, c)
        assertEquals(5, mapped.games.size) // the unscored date-only game is long past
        val game = mapped.games.first { it.home.school.id == "cleary" && it.away.school.id == "ltu" }
        assertEquals(68, game.home.score)
        assertEquals(85, game.away.score)
        assertEquals(GameStatus.FINISHED, game.status)
        assertTrue(game.isConference)
        assertEquals("https://whac.net/sports/mbkb/2026-27/boxscores/20261121_1tas.xml", game.statsURL)
        assertFalse(mapped.schools.any { it.id.startsWith("whac-") })
        val neutral = mapped.games.first { it.involves("madonna") }
        assertEquals("Union Commonwealth", neutral.home.school.name) // the row is Madonna's, at a neutral site
    }

    @Test fun prestoNamesThatContainAt() {
        val c = Conferences.hbcuac
        val (rows, ids, now) = presto("presto-hbcuac-mbkb.ics", c, "2026-11-25T00:00:00Z")
        assertEquals(4, rows.size)
        assertEquals(ids["suno"], rows[0].school?.id)
        assertEquals("New Orleans", rows[0].opponent?.title)
        assertEquals("A", rows[0].locationIndicator)
        assertEquals("Lakefront Arena", rows[0].location)
        assertEquals(ids["suno"], rows[1].school?.id)
        assertEquals(ids["voorhees"], rows[1].opponent?.id)
        assertEquals("H", rows[1].locationIndicator)
        assertEquals(89, rows[1].teamScore)
        assertEquals(true, rows[1].isConference)
        assertEquals("N", rows[2].locationIndicator)
        assertEquals(setOf(ids["suno"], ids["fisk"]), setOf(rows[2].school?.id, rows[2].opponent?.id))
        assertEquals(ids["fisk"], rows[3].school?.id)
        assertEquals("Cumberland (TN)", rows[3].opponent?.title)

        val mapped = FeedMapper.mapCatalog(rows, SampleData.forConference(c).schools, now, c)
        assertEquals(2, mapped.games.count { it.status == GameStatus.UPCOMING })
        assertEquals("suno", mapped.games.first { it.status == GameStatus.FINISHED }.home.school.id)
    }

    @Test fun prestoPlayoffs() {
        val c = Conferences.gpac
        val (rows, ids, now) = presto("presto-gpac-fball.ics", c, "2026-12-01T00:00:00Z")
        assertEquals(3, rows.size)
        assertEquals(ids["nwciowa"], rows[0].school?.id)
        assertEquals("P", rows[0].type)
        assertEquals("2026 NAIA Football Championship Series - First Round", rows[0].tournamentTitle)
        assertEquals("Adair-Austin Stadium, Wichita, Kan.", rows[0].location)
        assertEquals("NAIA Football Championship Series – Second Round", rows[1].tournamentTitle)
        assertEquals(false, rows[1].isConference) // two members, but a playoff
        assertEquals(ids["morningside"], rows[1].school?.id)
        assertEquals("https://prestolivestats.com/trsxf0cbff3yjwgx/c0usguk3709hjw7g", rows[2].statsURL)
        assertNull(rows[2].boxscoreURL)

        val mapped = FeedMapper.mapCatalog(rows, SampleData.forConference(c).schools, now, c)
        val next = mapped.games.first { it.status == GameStatus.UPCOMING }
        assertEquals("morningside", next.away.school.id)
        assertEquals("NAIA Football Championship Series - Quarterfinals", next.postseason)
        assertEquals("NAIA Football Championship Series - First Round", mapped.games.first().postseason)
    }

    @Test fun prestoSkipsCanceledAndPostponedGames() {
        val c = Conferences.aac
        val (rows, ids, _) = presto("presto-aac-wsoc.ics", c, "2026-08-25T00:00:00Z")
        assertEquals(4, rows.size) // canceled and postponed games are left out
        assertEquals("S", rows[0].type) // "Scrimmage - Younts Stadium"
        assertEquals(ids["columbiasc"], rows[0].school?.id)
        assertEquals(ids["bluefield"], rows[1].school?.id) // a forfeit still counts
        assertEquals(0, rows[1].teamScore)
        assertEquals(1, rows[1].opponentScore)
        assertNull(rows[1].location)
        assertEquals("Columbia, SC - Younts Stadium", rows[2].location)
        assertEquals(ids["bryan"], rows[3].school?.id) // tentative, but scored
        assertEquals("Bryan College, Dayton, Tenn.", rows[3].location)
    }

    // MARK: school wheel

    @Test
    fun schoolWheelListsEveryMemberOnce() {
        val all = SchoolDirectory.all
        assertEquals(all.size, all.map { it.school.id }.toSet().size)
        for (c in Conferences.all) for (id in c.fullMembers) {
            val e = SchoolDirectory.entry(id)
            assertNotNull("$id is missing", e)
            assertTrue("$id opens ${e!!.conference.id}", id in e.conference.fullMembers)
        }
        for (c in Conferences.all) for (id in c.affiliates.keys) assertNotNull("$id is missing", SchoolDirectory.entry(id))
        assertEquals(all.sortedWith(compareBy(String.CASE_INSENSITIVE_ORDER) { it.school.name }), all)
        // Arizona Christian plays Frontier football but belongs to the GSAC.
        assertEquals("gsac", SchoolDirectory.entry("acu")?.conference?.id)
        assertEquals("frontier", SchoolDirectory.entry("carroll")?.conference?.id)
        assertEquals('C', SchoolDirectory.entry("carroll")?.initial)
        assertTrue("every school files under a letter", all.all { it.initial in 'A'..'Z' })
    }

    @Test
    fun schoolSearchMatchesNamesAndConferences() {
        assertTrue(SchoolDirectory.search("fighting saints").any { it.school.id == "carroll" })
        val whac = SchoolDirectory.search("WHAC")
        assertEquals(Conferences.whac.fullMembers, whac.map { it.school.id }.toSet())
        assertEquals(SchoolDirectory.all.size, SchoolDirectory.search("  ").size)
        assertTrue(SchoolDirectory.search("zzzz").isEmpty())
    }

}
