package com.homestandlive.app.model

import java.time.ZoneId

// Conferences. Homestand Live covers small-college conferences one at a
// time: each runs the same SIDEARM site platform, so the same feeds (calendar
// JSON, standings pages, RSS) work for every conference once its schools are
// mapped. Port of Shared/Conference.swift; keep the two in step.

data class Conference(
    val id: String,
    val name: String,
    val shortName: String,
    val abbreviation: String,
    /** The conference website, e.g. "fcsports.org". */
    val host: String,
    val region: String,
    val colorHex: String,
    val timeZone: ZoneId,
    /** Feed school_id → app school id. */
    val schoolIDs: Map<Int, String>,
    /** Schools that play every conference sport. */
    val fullMembers: Set<String>,
    /** Schools that play only some of this conference's sports. */
    val affiliates: Map<String, Set<Sport>>,
    /** "Football affiliates", "Soccer affiliates". */
    val affiliateLabel: String,
    /** Sports with a standings page on the conference site (standings.aspx?path=). */
    val standingsSports: List<Sport>,
) {
    val baseURL get() = "https://$host"
}

object Conferences {
    val frontier = Conference(
        id = "frontier",
        name = "Frontier Conference",
        shortName = "Frontier",
        abbreviation = "FC",
        host = "fcsports.org",
        region = "Montana · Idaho · Oregon · the Dakotas",
        colorHex = "1F4E8C",
        timeZone = ZoneId.of("America/Denver"),
        schoolIDs = mapOf(
            1 to "cofi", 2 to "carroll", 3 to "umw", 4 to "uprov", 6 to "rocky",
            7 to "eou", 8 to "mtech", 9 to "sou", 11 to "msun", 13 to "acu",
            14 to "bell", 15 to "dakst", 16 to "bsc", 17 to "dsu", 18 to "msu",
            19 to "vcsu", 20 to "simpson",
        ),
        fullMembers = setOf("bell", "bsc", "carroll", "dakst", "dsu", "msu", "mtech", "umw", "msun", "uprov", "rocky", "vcsu"),
        affiliates = listOf("acu", "cofi", "eou", "simpson", "sou").associateWith { setOf(Sport.FOOTBALL) },
        affiliateLabel = "Football affiliates",
        standingsSports = listOf(
            Sport.FOOTBALL, Sport.MENS_BASKETBALL, Sport.WOMENS_BASKETBALL, Sport.VOLLEYBALL,
            Sport.BASEBALL, Sport.SOFTBALL,
        ),
    )

    val cascade = Conference(
        id = "cascade",
        name = "Cascade Collegiate Conference",
        shortName = "Cascade",
        abbreviation = "CCC",
        host = "cascadeconference.org",
        region = "Oregon · Washington · Idaho",
        colorHex = "2E7D5B",
        timeZone = ZoneId.of("America/Los_Angeles"),
        schoolIDs = mapOf(
            3 to "wpc", 4 to "nu", 6 to "oit", 7 to "sou", 8 to "eou", 9 to "tesc",
            10 to "corban", 11 to "cofi", 18 to "lcsc", 21 to "wwu", 22 to "carroll",
            23 to "rocky", 35 to "bushnell",
        ),
        fullMembers = setOf("bushnell", "cofi", "corban", "eou", "tesc", "lcsc", "nu", "oit", "sou", "wwu", "wpc"),
        affiliates = listOf("carroll", "rocky", "uprov").associateWith { setOf(Sport.MENS_SOCCER, Sport.WOMENS_SOCCER) } +
            ("simpson" to setOf(Sport.BEACH_VOLLEYBALL)),
        affiliateLabel = "Soccer & beach volleyball affiliates",
        standingsSports = listOf(
            Sport.VOLLEYBALL, Sport.MENS_SOCCER, Sport.WOMENS_SOCCER, Sport.MENS_BASKETBALL, Sport.WOMENS_BASKETBALL,
            Sport.BASEBALL, Sport.SOFTBALL, Sport.BEACH_VOLLEYBALL,
        ),
    )

    /** Every conference with live data, in wheel order. */
    val all = listOf(frontier, cascade)

    fun byId(id: String?) = all.firstOrNull { it.id == id }
}

/** What this build of the app offers. Keep in step with Swift's Edition
 *  (Shared/Conference.swift).
 *
 *  Store version 1 is the Frontier Conference only. The all-NAIA version
 *  lists every conference here; the conference wheel comes back by itself
 *  once there is more than one. */
object Edition {
    val conferences: List<Conference> = listOf(Conferences.frontier)

    /** Bundled sample games fill the screens until live data arrives (handy
     *  for demos). Off for store builds, so nobody ever sees made-up results
     *  for real schools; the screens say "Loading…" or "Couldn't connect". */
    const val SAMPLE_GAMES = false

    /** More than one conference: launch shows the wheel, Home can switch. */
    val picksConference: Boolean get() = conferences.size > 1

    /** The saved conference if this build still offers it, else the first. */
    fun conference(id: String?): Conference = conferences.firstOrNull { it.id == id } ?: conferences.first()
}
