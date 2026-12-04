package com.homestandlive.app.data

import com.homestandlive.app.model.Game
import com.homestandlive.app.model.GameStatus
import com.homestandlive.app.model.GameTeamSide
import com.homestandlive.app.model.MeetEntry
import com.homestandlive.app.model.NewsItem
import com.homestandlive.app.model.School
import com.homestandlive.app.model.Sport
import com.homestandlive.app.model.StandingRow
import com.homestandlive.app.model.StandingsTable
import com.homestandlive.app.model.StatLine
import java.time.Instant
import java.time.LocalDate
import java.time.LocalTime
import java.time.ZoneId

// Offline demo data, the same as Shared/SampleData.swift, so every screen
// renders without a network. Live data from fcsports.org replaces it.

object SampleData {

    // MARK: Schools

    val montanaTech = School("mtech", "Montana Tech", "Orediggers", "MTECH", "1E5945", "B3A369", "https://www.youtube.com/@MontanaTechAthletics/streams")
    val carroll = School("carroll", "Carroll", "Fighting Saints", "CARR", "5E2129", "C9A26B", "https://www.youtube.com/@carrollathletics")
    val collegeOfIdaho = School("cofi", "College of Idaho", "Yotes", "C of I", "4B2E83", "F2B01E")
    val easternOregon = School("eou", "Eastern Oregon", "Mountaineers", "EOU", "00335B", "F2B01E")
    val rockyMountain = School("rocky", "Rocky Mountain", "Battlin' Bears", "RMC", "006341", "FFFFFF", "https://gobattlinbears.com")
    val montanaWestern = School("umw", "Montana Western", "Bulldogs", "UMW", "A6192E", "0B1220")
    val msuNorthern = School("msun", "MSU-Northern", "Lights", "MSUN", "6A1F44", "C9A26B")
    val providence = School("uprov", "Providence", "Argos", "UP", "6B1F2A", "B3A369", "https://www.youtube.com/@universityofprovidenceargo2651")
    val dickinsonState = School("dsu", "Dickinson State", "Blue Hawks", "DSU", "003A70", "9EA2A2", "https://www.youtube.com/@bluehawksportsnetwork")
    val dakotaState = School("dakst", "Dakota State", "Trojans", "DAKST", "00447C", "F2B01E")
    val mayvilleState = School("msu", "Mayville State", "Comets", "MAYV", "003057", "E5484D")
    val valleyCity = School("vcsu", "Valley City State", "Vikings", "VCSU", "8A1538", "9EA2A2")
    val bellevue = School("bell", "Bellevue", "Bruins", "BELL", "46166B", "9EA2A2", "https://www.youtube.com/@BellevueBruins/streams")
    val bismarckState = School("bsc", "Bismarck State", "Mystics", "BSC", "F4633A", "0B1220")
    val southernOregon = School("sou", "Southern Oregon", "Raiders", "SOU", "9D2235", "0B1220")
    val arizonaChristian = School("acu", "Arizona Christian", "Firestorm", "ACU", "8B0E04", "F2B01E")
    val simpson = School("simpson", "Simpson", "Red Hawks", "SIMP", "A6192E", "0B1220")

    /** 12 full members play every Frontier sport; these 5 affiliates play
     *  Frontier football only (source: the conference calendar feed). */
    val footballAffiliateIDs = setOf("acu", "cofi", "eou", "simpson", "sou")

    val schools = listOf(
        arizonaChristian, bellevue, bismarckState, carroll, collegeOfIdaho,
        dakotaState, dickinsonState, easternOregon, mayvilleState, montanaTech,
        montanaWestern, msuNorthern, providence, rockyMountain, simpson,
        southernOregon, valleyCity,
    )

    private const val PLAYOFFS = "NAIA Football Championship Series"

    // MARK: Dates (relative to "now" so the demo always looks alive)

    private fun at(dayOffset: Long, hour: Int, minute: Int = 0): Instant {
        val zone = ZoneId.systemDefault()
        return LocalDate.now(zone).plusDays(dayOffset).atTime(LocalTime.of(hour.coerceIn(0, 23), minute))
            .atZone(zone).toInstant()
    }

    private val hourNow get() = java.time.LocalTime.now().hour

    private fun side(s: School, score: Int? = null, record: String? = null, rank: Int? = null) =
        GameTeamSide(s, score, record, rank)

    // MARK: Games

    val liveGame by lazy {
        Game(
            id = "live-mbb-mtech-carroll", sport = Sport.MENS_BASKETBALL,
            home = side(montanaTech, 54, "7-1", 6), away = side(carroll, 49, "6-2", 14),
            date = at(0, maxOf(hourNow - 1, 0)), status = GameStatus.LIVE,
            period = "2nd Half · 12:48", venue = "Kelvin Sampson Court, Butte",
            videoURL = "https://www.youtube.com/@MontanaTechAthletics/streams",
            statsURL = "https://naiastats.prestosports.com/sports/mbkb/2026-27/boxscores/20261203_18a5.xml",
        )
    }

    private val liveGame2 by lazy {
        Game(
            id = "live-wbb-prov-rocky", sport = Sport.WOMENS_BASKETBALL,
            home = side(rockyMountain, 31, "5-3"), away = side(providence, 38, "8-1", 19),
            date = at(0, maxOf(hourNow - 1, 0), 30), status = GameStatus.LIVE,
            period = "3rd Quarter · 04:12", venue = "Fortin Center, Billings",
            videoURL = "https://gobattlinbears.com",
            statsURL = "https://naiastats.prestosports.com/sports/wbkb/2026-27/boxscores/20261203_hdz6.xml",
        )
    }

    private val upcomingGames by lazy {
        listOf(
            Game("u1", Sport.MENS_BASKETBALL, side(bellevue, record = "6-3"), side(bismarckState, record = "4-5"),
                at(1, 18), GameStatus.UPCOMING, venue = "Bruin Arena, Bellevue",
                videoURL = "https://www.youtube.com/@BellevueBruins/streams"),
            Game("u2", Sport.WOMENS_BASKETBALL, side(dakotaState, record = "7-4"), side(dickinsonState, record = "5-6"),
                at(1, 16), GameStatus.UPCOMING, venue = "DSU Fieldhouse, Madison",
                videoURL = "https://www.youtube.com/@bluehawksportsnetwork"),
            Game("u3", Sport.WOMENS_BASKETBALL, side(carroll, record = "9-2", rank = 11), side(msuNorthern, record = "2-7"),
                at(1, 17), GameStatus.UPCOMING, venue = "PE Center, Helena",
                videoURL = "https://www.youtube.com/@carrollathletics"),
            Game("u4", Sport.FOOTBALL, side(collegeOfIdaho, record = "11-0", rank = 1), side(montanaTech, record = "11-1", rank = 4),
                at(4, 13), GameStatus.UPCOMING, venue = "NAIA Quarterfinal · Simplot Stadium, Caldwell",
                videoURL = "https://www.youtube.com/@MontanaTechAthletics/streams", postseason = PLAYOFFS),
            Game("u5", Sport.MENS_BASKETBALL, side(montanaWestern, record = "4-6"), side(dickinsonState, record = "6-4"),
                at(2, 19), GameStatus.UPCOMING, venue = "Straugh Gymnasium, Dillon"),
            // Indoor track opens: one card per meet, every conference team entered
            meet("m-witrack", Sport.WOMENS_INDOOR_TRACK, "Mike Thorson Open", at(1, 12), GameStatus.UPCOMING,
                listOf(MeetEntry(valleyCity), MeetEntry(mayvilleState), MeetEntry(dickinsonState))),
            meet("m-mitrack", Sport.MENS_INDOOR_TRACK, "Mike Thorson Open", at(1, 12), GameStatus.UPCOMING,
                listOf(MeetEntry(valleyCity), MeetEntry(mayvilleState), MeetEntry(dickinsonState))),
        )
    }

    private val finishedGames by lazy {
        listOf(
            // Women's half of tonight's Carroll at Montana Tech doubleheader
            Game("dh-wbb-mtech-carroll", Sport.WOMENS_BASKETBALL, side(montanaTech, 63, "8-2", 6), side(carroll, 70, "10-2", 11),
                at(0, maxOf(hourNow - 3, 0)), GameStatus.FINISHED, "Final", "Kelvin Sampson Court, Butte",
                videoURL = "https://www.youtube.com/@MontanaTechAthletics/streams"),
            Game("f1", Sport.FOOTBALL, side(montanaTech, 28, "11-1", 4), side(easternOregon, 0, "9-3", 17),
                at(-3, 13), GameStatus.FINISHED, "Final", "NAIA Second Round · Butte",
                videoURL = "https://www.youtube.com/@MontanaTechAthletics/streams", postseason = PLAYOFFS),
            Game("f2", Sport.FOOTBALL, side(collegeOfIdaho, 49, "11-0", 1), side(valleyCity, 7, "8-3"),
                at(-3, 12), GameStatus.FINISHED, "Final", "NAIA Second Round · Caldwell", postseason = PLAYOFFS),
            Game("f3", Sport.MENS_BASKETBALL, side(mayvilleState, 82, "7-4"), side(valleyCity, 61, "2-8"),
                at(-2, 19), GameStatus.FINISHED, "Final", "Comet Fieldhouse, Mayville"),
            Game("f4", Sport.WOMENS_BASKETBALL, side(montanaTech, 74, "8-1", 6), side(montanaWestern, 58, "4-6"),
                at(-1, 18), GameStatus.FINISHED, "Final", "Kelvin Sampson Court, Butte",
                videoURL = "https://www.youtube.com/@MontanaTechAthletics/streams"),
            Game("f5", Sport.VOLLEYBALL, side(carroll, 3, "26-6"), side(providence, 1, "22-9"),
                at(-4, 19), GameStatus.FINISHED, "Final", "PE Center, Helena",
                videoURL = "https://www.youtube.com/@carrollathletics"),
        )
    }

    val allGames: List<Game> get() = listOf(liveGame, liveGame2) + upcomingGames + finishedGames

    /** A sample meet: an all-day card with the conference teams entered. */
    fun meet(id: String, sport: Sport, name: String, date: Instant, status: GameStatus, entries: List<MeetEntry>,
             venue: String? = null, results: String? = null, postseason: String? = null): Game {
        val host = School("meet-$id", name, "", FeedMapper.abbreviation(name), "3D4759", "9EA2A2")
        return Game(id, sport, GameTeamSide(entries.first().school), GameTeamSide(host), date, status,
            if (status == GameStatus.FINISHED) "Final" else null, venue, statsURL = results, isConference = false,
            postseason = postseason, meet = name, entries = entries, allDay = true)
    }

    // MARK: News

    val news by lazy {
        listOf(
            NewsItem("n1", "2026-27 Erck Hotels/Frontier Conference Men's Basketball Players of the Week – No. 6 Edition Announced",
                Sport.MENS_BASKETBALL, at(-1, 9),
                "Weekly honors go to Rocky Mountain's Kuon Kuon on defense and Mayville State's leading scorer on offense after a two-win week.",
                "https://fcsports.org/news/2026/11/30/2026-27-erck-hotels-frontier-conference-mens-basketball-players-of-the-week-no-6-edition-announced.aspx"),
            NewsItem("n2", "Montana Tech Sweeps Sixth Edition of Women's Basketball Weekly Honors",
                Sport.WOMENS_BASKETBALL, at(-1, 8),
                "Oredigger standouts claim both offensive and defensive player of the week after an unbeaten stretch at home.",
                "https://fcsports.org/news/2026/11/30/montana-tech-sweeps-sixth-edition-of-2026-27-erck-hotels-frontier-conference-womens-basketball-weekly-honors.aspx"),
            NewsItem("n3", "College of Idaho, Montana Tech Advance to NAIA Football Championship Series Quarterfinals",
                Sport.FOOTBALL, at(-3, 20),
                "The Yotes rolled with 49 unanswered points while the Orediggers blanked No. 17 Eastern Oregon 28-0 in Butte.",
                "https://fcsports.org/news/2026/11/29/college-of-idaho-montana-tech-advance-to-naia-football-championship-series-quarterfinals.aspx"),
            NewsItem("n4", "No. 4 Montana Tech Shuts Out No. 17 Eastern Oregon, Advances to NAIA Quarterfinals",
                Sport.FOOTBALL, at(-3, 18),
                "A dominant defensive effort sends the Orediggers to the quarterfinals for the second straight season.",
                "https://fcsports.org/news/2026/11/28/no-4-montana-tech-shuts-out-no-17-eastern-oregon.aspx"),
            NewsItem("n5", "Football's Kautzman Named Mitchell Award Semifinalist", Sport.FOOTBALL, at(-5, 10),
                "The senior quarterback is among 12 national semifinalists for the NAIA's top player honor."),
            NewsItem("n6", "ACU Shows Out With 47 NAIA Scholar Athletes", null, at(-6, 12),
                "Arizona Christian leads the conference in fall scholar-athlete honorees."),
        )
    }

    // MARK: Standings

    private fun row(s: School, div: String, conf: String, overall: String, rank: Int? = null, clinched: Boolean = false) =
        StandingRow(s, div, conf, overall, rank, clinched)

    val footballStandings = StandingsTable(
        Sport.FOOTBALL, "2026", listOf(
            row(montanaTech, "East", "6-0", "11-1", 4, true),
            row(rockyMountain, "East", "4-2", "5-5"),
            row(dickinsonState, "East", "4-2", "5-6"),
            row(dakotaState, "East", "3-3", "7-4"),
            row(mayvilleState, "East", "3-3", "7-4"),
            row(valleyCity, "East", "3-3", "8-3"),
            row(msuNorthern, "East", "0-6", "0-11"),
            row(collegeOfIdaho, "West", "6-0", "11-0", 1, true),
            row(easternOregon, "West", "5-1", "9-3", 17),
            row(carroll, "West", "4-2", "7-3", 14),
            row(southernOregon, "West", "3-3", "6-5"),
            row(arizonaChristian, "West", "2-4", "4-7"),
            row(montanaWestern, "West", "1-5", "3-7"),
            row(simpson, "West", "0-6", "1-10"),
        )
    )

    val mbbStandings = StandingsTable(
        Sport.MENS_BASKETBALL, "2026-27", listOf(
            row(montanaTech, "", "4-0", "7-1", 6),
            row(carroll, "", "3-1", "6-2", 14),
            row(dickinsonState, "", "3-1", "6-4"),
            row(mayvilleState, "", "2-2", "7-4"),
            row(bellevue, "", "2-2", "6-3"),
            row(providence, "", "2-2", "5-4"),
            row(dakotaState, "", "2-2", "6-5"),
            row(rockyMountain, "", "1-3", "4-5"),
            row(montanaWestern, "", "1-3", "4-6"),
            row(msuNorthern, "", "1-3", "3-5"),
            row(bismarckState, "", "1-3", "4-5"),
            row(valleyCity, "", "0-4", "2-8"),
        )
    )

    val wbbStandings = StandingsTable(
        Sport.WOMENS_BASKETBALL, "2026-27", listOf(
            row(providence, "", "4-0", "8-1", 19),
            row(montanaTech, "", "3-1", "8-1", 6),
            row(carroll, "", "3-1", "9-2", 11),
            row(dakotaState, "", "2-2", "7-4"),
            row(bellevue, "", "2-2", "6-4"),
            row(dickinsonState, "", "2-2", "5-6"),
            row(mayvilleState, "", "2-2", "5-5"),
            row(rockyMountain, "", "1-3", "5-3"),
            row(bismarckState, "", "1-3", "4-6"),
            row(valleyCity, "", "1-3", "3-7"),
            row(msuNorthern, "", "1-3", "2-7"),
            row(montanaWestern, "", "0-4", "4-6"),
        )
    )

    val vbStandings = StandingsTable(
        Sport.VOLLEYBALL, "2026", listOf(
            row(carroll, "", "20-2", "26-6", clinched = true),
            row(providence, "", "18-4", "22-9"),
            row(dickinsonState, "", "16-6", "21-10"),
            row(bellevue, "", "15-7", "20-11"),
            row(dakotaState, "", "13-9", "17-14"),
            row(mayvilleState, "", "12-10", "15-15"),
            row(rockyMountain, "", "10-12", "13-17"),
            row(montanaTech, "", "9-13", "12-18"),
            row(valleyCity, "", "7-15", "9-21"),
            row(bismarckState, "", "5-17", "8-22"),
            row(montanaWestern, "", "4-18", "6-24"),
            row(msuNorthern, "", "3-19", "4-26"),
        )
    )

    val standings = listOf(footballStandings, mbbStandings, wbbStandings, vbStandings)

    val set: SampleSet get() = SampleSet(schools, allGames, news, standings)

    /** Conferences with bundled demo games (sample mode only). */
    private val demoSets: Map<String, () -> SampleSet> = mapOf(
        "frontier" to { set },
        CascadeSample.ID to { CascadeSample.set },
    )

    /** A conference's schools, plus its demo games where it has them. Every
     *  other conference's schools are in NAIASample (no demo games). */
    fun forConference(conference: com.homestandlive.app.model.Conference): SampleSet =
        demoSets[conference.id]?.invoke()
            ?: SampleSet(NAIASample.schools[conference.id].orEmpty(), emptyList(), emptyList(), emptyList())

    /** Demo box score for games with no real stats (sample mode only). */
    val liveStats = listOf(
        StatLine("Field Goals", "19-41 (46%)", "21-44 (48%)"),
        StatLine("3-Pointers", "6-17", "7-19"),
        StatLine("Free Throws", "5-7", "5-6"),
        StatLine("Rebounds", "22", "26"),
        StatLine("Assists", "11", "14"),
        StatLine("Turnovers", "9", "7"),
        StatLine("Largest Lead", "8", "7"),
    )
}
