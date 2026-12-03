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
import java.time.Instant
import java.time.LocalDate
import java.time.LocalTime
import java.time.ZoneId

/** One conference's offline demo data. */
data class SampleSet(
    val schools: List<School>,
    val games: List<Game>,
    val news: List<NewsItem>,
    val standings: List<StandingsTable>,
)

// Cascade Collegiate Conference demo data (same as Shared/CascadeSample.swift).
// Standings are the real early-December 2026 tables from cascadeconference.org;
// games follow that week's slate (NAIA volleyball nationals in Sioux City,
// conference basketball openers, NAIA soccer) with sample scores.

object CascadeSample {
    const val ID = "cascade"
    private val s = SampleData

    val bushnell = School("bushnell", "Bushnell", "Beacons", "BU", "004B87", "F2A900")
    val corban = School("corban", "Corban", "Warriors", "CRB", "002D72", "C99700")
    val evergreen = School("tesc", "Evergreen", "Geoducks", "TESC", "00573F", "A2AAAD")
    val lcState = School("lcsc", "Lewis-Clark State", "Warriors", "LCSC", "002F6C", "C8102E")
    val northwest = School("nu", "Northwest", "Eagles", "NU", "1C3F94", "F2B01E")
    val oregonTech = School("oit", "Oregon Tech", "Owls", "OIT", "003865", "FFC72C")
    val wallaWalla = School("wwu", "Walla Walla", "Wolves", "WWU", "00205B", "B9975B")
    val warnerPacific = School("wpc", "Warner Pacific", "Knights", "WPC", "00539B", "8DC63F")

    /** 11 full members, then the three Frontier schools that play Cascade
     *  soccer and Simpson (beach volleyball). */
    val schools = listOf(
        bushnell, s.collegeOfIdaho, corban, s.easternOregon, evergreen, lcState,
        northwest, oregonTech, s.southernOregon, wallaWalla, warnerPacific,
        s.carroll, s.providence, s.rockyMountain, s.simpson,
    )

    private fun opp(name: String, abbr: String, color: String = "3D4759") =
        School("opp-" + name.lowercase().replace(" ", "-"), name, "", abbr, color, "9EA2A2")

    private val cumberlands = opp("Cumberlands", "UC", "6A1F44")
    private val taylor = opp("Taylor", "TAY", "4B2E83")
    private val midland = opp("Midland", "MID", "E87722")
    private val ottawaAZ = opp("Ottawa (Ariz.)", "OUAZ", "000000")
    private val centralMethodist = opp("Central Methodist", "CMU", "4B2E83")
    private val tennWesleyan = opp("Tennessee Wesleyan", "TWU", "582C83")
    private val okWesleyan = opp("Oklahoma Wesleyan", "OKWU", "B3121B")

    private const val VB_NATIONALS = "NAIA Volleyball Championships"
    private const val SIOUX_CITY = "NAIA Championships · Sioux City, Iowa"

    private fun at(dayOffset: Long, hour: Int, minute: Int = 0): Instant {
        val zone = ZoneId.systemDefault()
        return LocalDate.now(zone).plusDays(dayOffset).atTime(LocalTime.of(hour.coerceIn(0, 23), minute)).atZone(zone).toInstant()
    }

    private val hourNow get() = LocalTime.now().hour
    private fun side(sc: School, score: Int? = null, record: String? = null, rank: Int? = null) = GameTeamSide(sc, score, record, rank)

    val games: List<Game>
        get() = listOf(
            // Live: NAIA volleyball nationals, pool play
            Game("c-live-vb-sou-lcsc", Sport.VOLLEYBALL, side(lcState, 1, "22-9"), side(s.southernOregon, 1, "25-10"),
                at(0, maxOf(hourNow - 1, 0)), GameStatus.LIVE, "3rd Set", SIOUX_CITY,
                videoURL = "https://naianetwork.com", isConference = false, postseason = VB_NATIONALS),
            Game("c-live-vb-cofi-uc", Sport.VOLLEYBALL, side(cumberlands, 0), side(s.collegeOfIdaho, 2, "27-3"),
                at(0, maxOf(hourNow - 1, 0), 15), GameStatus.LIVE, "3rd Set", SIOUX_CITY,
                videoURL = "https://naianetwork.com", isConference = false, postseason = VB_NATIONALS),

            // Upcoming
            Game("c-u1", Sport.VOLLEYBALL, side(s.collegeOfIdaho, record = "27-3"), side(taylor),
                at(1, 12), GameStatus.UPCOMING, venue = SIOUX_CITY, videoURL = "https://naianetwork.com",
                isConference = false, postseason = VB_NATIONALS),
            Game("c-u2", Sport.VOLLEYBALL, side(s.southernOregon, record = "25-10"), side(corban, record = "25-9", rank = 4),
                at(1, 12), GameStatus.UPCOMING, venue = SIOUX_CITY, videoURL = "https://naianetwork.com",
                isConference = false, postseason = VB_NATIONALS),
            Game("c-u3", Sport.VOLLEYBALL, side(s.easternOregon, record = "34-2"), side(midland),
                at(1, 15, 30), GameStatus.UPCOMING, venue = SIOUX_CITY, videoURL = "https://naianetwork.com",
                isConference = false, postseason = VB_NATIONALS),
            Game("c-u4", Sport.WOMENS_SOCCER, side(s.collegeOfIdaho, record = "20-3"), side(centralMethodist),
                at(1, 10), GameStatus.UPCOMING, venue = "NAIA Championships · Decatur, Ala.",
                isConference = false, postseason = "NAIA Women's Soccer Championships"),
            Game("c-u5", Sport.WOMENS_BASKETBALL, side(wallaWalla, record = "0-5"), side(s.collegeOfIdaho, record = "2-5"),
                at(1, 12), GameStatus.UPCOMING, venue = "College Place, Wash."),
            Game("c-u6", Sport.MENS_BASKETBALL, side(wallaWalla, record = "0-7"), side(s.collegeOfIdaho, record = "7-1"),
                at(1, 14), GameStatus.UPCOMING, venue = "College Place, Wash."),
            Game("c-u7", Sport.WOMENS_BASKETBALL, side(lcState, record = "5-3"), side(s.easternOregon, record = "4-4"),
                at(1, 17, 30), GameStatus.UPCOMING, venue = "Lewiston, Idaho"),
            Game("c-u8", Sport.MENS_BASKETBALL, side(lcState, record = "5-3"), side(s.easternOregon, record = "6-1"),
                at(1, 19, 30), GameStatus.UPCOMING, venue = "Lewiston, Idaho"),
            Game("c-u9", Sport.MENS_BASKETBALL, side(bushnell, record = "4-5"), side(warnerPacific, record = "2-3"),
                at(2, 18), GameStatus.UPCOMING, venue = "Eugene, Ore.",
                videoURL = "https://www.youtube.com/@BushnellBeacons/streams"),
            // Wrestling: a conference dual, scored head to head
            Game("c-u10", Sport.WRESTLING, side(s.southernOregon, record = "3-1"), side(corban, record = "2-2"),
                at(2, 19), GameStatus.UPCOMING, venue = "McNeal Pavilion, Ashland"),
            s.meet("c-m1", Sport.WOMENS_WRESTLING, "Southern Oregon Open", at(4, 12), GameStatus.UPCOMING,
                listOf(MeetEntry(s.southernOregon), MeetEntry(corban)), venue = "Ashland, Ore."),

            // Finals
            Game("c-f1", Sport.VOLLEYBALL, side(s.easternOregon, 3, "34-2"), side(ottawaAZ, 0),
                at(-1, 16, 30), GameStatus.FINISHED, "Final", SIOUX_CITY, videoURL = "https://naianetwork.com",
                isConference = false, postseason = VB_NATIONALS),
            Game("c-f2", Sport.VOLLEYBALL, side(lcState, 3, "22-9"), side(corban, 1, "25-9", 4),
                at(-1, 13), GameStatus.FINISHED, "Final", SIOUX_CITY, videoURL = "https://naianetwork.com",
                isConference = false, postseason = VB_NATIONALS),
            // Conference openers at Corban: a women's/men's doubleheader
            Game("c-f3", Sport.WOMENS_BASKETBALL, side(corban, 68, "6-2"), side(bushnell, 51, "2-6"),
                at(-2, 17, 30), GameStatus.FINISHED, "Final", "Salem, Ore."),
            Game("c-f4", Sport.MENS_BASKETBALL, side(corban, 70, "3-4"), side(bushnell, 72, "4-5"),
                at(-2, 19, 30), GameStatus.FINISHED, "Final", "Salem, Ore."),
            Game("c-f5", Sport.WOMENS_SOCCER, side(tennWesleyan, 0), side(s.collegeOfIdaho, 3, "20-3"),
                at(-3, 13), GameStatus.FINISHED, "Final", "NAIA Championships · Decatur, Ala.",
                isConference = false, postseason = "NAIA Women's Soccer Championships"),
            Game("c-f6", Sport.MENS_SOCCER, side(okWesleyan, 1), side(s.rockyMountain, 1, "14-0-5"),
                at(-3, 13), GameStatus.FINISHED, "Final", "NAIA Championships · Orange Beach, Ala.",
                isConference = false, postseason = "NAIA Men's Soccer Championships"),
            // A wrestling tournament: team finishes, not a score
            s.meet("c-m2", Sport.WRESTLING, "Clackamas Open", at(-4, 12), GameStatus.FINISHED,
                listOf(MeetEntry(s.southernOregon, "2nd of 12 Teams"), MeetEntry(corban, "5th of 12 Teams")),
                venue = "Oregon City, Ore."),
        )

    val news: List<NewsItem>
        get() = listOf(
            NewsItem("c-n1", "Eastern Oregon Sweeps Ottawa to Open Pool Play at Volleyball Nationals", Sport.VOLLEYBALL, at(-1, 20),
                "The Mountaineers dropped just 41 points across three sets in Sioux City."),
            NewsItem("c-n2", "LC State Takes Down No. 4 Corban on the National Stage", Sport.VOLLEYBALL, at(-1, 17),
                "The Warriors won in four to grab the early lead in their pool."),
            NewsItem("c-n3", "Bushnell's Late Three Edges Corban in Men's Basketball Opener", Sport.MENS_BASKETBALL, at(-2, 22),
                "The Beacons hit the go-ahead shot in the final seconds to start Cascade play 1-0."),
            NewsItem("c-n4", "Corban Women's Defense Holds Bushnell in Cascade Opener", Sport.WOMENS_BASKETBALL, at(-2, 20),
                "The Warriors held the Beacons to 51 points at home."),
            NewsItem("c-n5", "College of Idaho Women's Soccer Advances at the NAIA Championships", Sport.WOMENS_SOCCER, at(-3, 18),
                "The Yotes shut out Tennessee Wesleyan 3-0 in Decatur."),
            NewsItem("c-n6", "Cascade Basketball Season Previews", Sport.MENS_BASKETBALL, at(-2, 9),
                "College of Idaho and Corban are picked to lead the men's and women's races."),
        )

    private fun row(sc: School, conf: String, overall: String, clinched: Boolean = false) =
        StandingRow(sc, "", conf, overall, null, clinched)

    val standings = listOf(
        StandingsTable(Sport.MENS_BASKETBALL, "2026-27", listOf(
            row(bushnell, "1-0", "4-5"), row(s.collegeOfIdaho, "0-0", "7-1"), row(s.easternOregon, "0-0", "6-1"),
            row(oregonTech, "0-0", "6-2"), row(s.southernOregon, "0-0", "6-2"), row(lcState, "0-0", "5-3"),
            row(northwest, "0-0", "3-2"), row(corban, "0-1", "3-4"), row(warnerPacific, "0-0", "2-3"),
            row(evergreen, "0-0", "0-0"), row(wallaWalla, "0-0", "0-7"),
        )),
        StandingsTable(Sport.WOMENS_BASKETBALL, "2026-27", listOf(
            row(corban, "1-0", "6-2"), row(oregonTech, "0-0", "5-2"), row(northwest, "0-0", "4-2"),
            row(lcState, "0-0", "5-3"), row(s.easternOregon, "0-0", "4-4"), row(s.southernOregon, "0-0", "4-4"),
            row(s.collegeOfIdaho, "0-0", "2-5"), row(bushnell, "0-1", "2-6"), row(evergreen, "0-0", "1-4"),
            row(warnerPacific, "0-0", "1-5"), row(wallaWalla, "0-0", "0-5"),
        )),
        StandingsTable(Sport.VOLLEYBALL, "2026", listOf(
            row(s.collegeOfIdaho, "18-2", "26-3", true), row(s.easternOregon, "18-2", "33-2", true),
            row(corban, "16-4", "25-8"), row(s.southernOregon, "13-7", "24-10"), row(lcState, "12-8", "21-9"),
            row(bushnell, "12-8", "18-12"), row(oregonTech, "9-11", "15-14"), row(wallaWalla, "5-15", "5-18"),
            row(northwest, "5-15", "9-20"), row(evergreen, "2-18", "3-21"), row(warnerPacific, "0-20", "0-21"),
        )),
        StandingsTable(Sport.MENS_SOCCER, "2026", listOf(
            row(s.rockyMountain, "11-0-1", "14-0-5", true), row(s.carroll, "8-3-1", "9-6-2"),
            row(s.southernOregon, "7-3-2", "13-4-3"), row(s.easternOregon, "6-2-4", "10-4-6"),
            row(s.collegeOfIdaho, "6-2-4", "6-6-5"), row(bushnell, "6-3-3", "10-4-5"), row(oregonTech, "4-5-3", "7-5-7"),
            row(warnerPacific, "4-7-1", "6-9-3"), row(wallaWalla, "3-6-3", "3-9-3"), row(evergreen, "3-8-1", "5-8-3"),
            row(corban, "2-6-4", "5-6-4"), row(s.providence, "2-9-1", "2-11-1"), row(northwest, "2-10", "4-12-1"),
        )),
        StandingsTable(Sport.WOMENS_SOCCER, "2026", listOf(
            row(s.collegeOfIdaho, "10-2", "19-3", true), row(s.southernOregon, "8-2-2", "12-3-6"),
            row(s.rockyMountain, "8-4", "8-8-2"), row(s.easternOregon, "8-4", "13-6-1"), row(northwest, "8-4", "9-7"),
            row(s.carroll, "6-2-4", "7-4-7"), row(corban, "5-5-2", "7-9-3"), row(bushnell, "5-6-1", "6-8-3"),
            row(warnerPacific, "4-5-3", "5-6-4"), row(s.providence, "4-8", "4-11"), row(oregonTech, "2-7-3", "5-9-3"),
            row(evergreen, "1-9-2", "1-10-3"), row(wallaWalla, "0-11-1", "0-12-1"),
        )),
        // Last spring's final table (real, cascadeconference.org)
        StandingsTable(Sport.BEACH_VOLLEYBALL, "2026", listOf(
            row(s.southernOregon, "14-1", "24-3", true), row(corban, "13-2", "28-8"),
            row(s.collegeOfIdaho, "7-8", "7-10"), row(bushnell, "7-8", "9-14"),
            row(northwest, "4-11", "4-11"), row(s.simpson, "0-15", "0-21"),
        )),
    )

    val set: SampleSet get() = SampleSet(schools, games, news, standings)
}
