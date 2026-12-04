package com.homestandlive.app.model

import java.time.ZoneId

// Conferences. Homestand Live covers small-college conferences one at a
// time: each site runs on SIDEARM or PrestoSports (FeedPlatform), so the same
// feeds work for every conference on a platform once its schools are mapped.
// Port of Shared/Conference.swift; keep the two in step.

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
    /** The site's own standings path where it isn't the usual one
     *  (sport.calendarPath), e.g. "vball" or "wbb". */
    val standingsPaths: Map<Sport, String> = emptyMap(),
    /** Other names the site uses for a school, in standings tables or feed
     *  titles ("Webber Int'l", "Bethel University (Tenn.)") → app school id. */
    val schoolNames: Map<String, String> = emptyMap(),
    /** Which site platform serves the feeds. */
    val platform: FeedPlatform = FeedPlatform.SIDEARM,
    /** PrestoSports only: the sports with an iCalendar schedule feed. */
    val prestoSports: List<Sport> = emptyList(),
) {
    val baseURL get() = "https://$host"

    /** The site's news RSS. */
    val newsURL: String
        get() = when (platform) {
            FeedPlatform.SIDEARM -> "$baseURL/rss.aspx"
            FeedPlatform.PRESTO -> "$baseURL/landing/headlines-featured?feed=rss_2.0"
        }

    /** standings.aspx?path= for a sport on this conference's site. */
    fun standingsPath(sport: Sport): String? = standingsPaths[sport] ?: sport.calendarPath

    /** The app school id for another name the site uses, in any case. */
    fun schoolId(named: String): String? {
        val key = named.trim().lowercase()
        return schoolNames.entries.firstOrNull { it.key.lowercase() == key }?.value
    }
}

/** The site platforms whose feeds the apps read. */
enum class FeedPlatform {
    /** SIDEARM: one calendar JSON for every sport, standings pages, rss.aspx. */
    SIDEARM,

    /** PrestoSports: one iCalendar feed per sport (PrestoCalendar), the
     *  headlines RSS, no standings yet. */
    PRESTO,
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

    // The rest of the NAIA's conferences, from tools/naia/data.mjs.
    // BEGIN NAIA (generated by tools/naia/generate.mjs; edit tools/naia/data.mjs)
    val gsac = Conference(
        id = "gsac",
        name = "Great Southwest Athletic Conference",
        shortName = "Great Southwest",
        abbreviation = "GSAC",
        host = "gsacsports.org",
        region = "California · Arizona · Nevada",
        colorHex = "9E3A26",
        timeZone = ZoneId.of("America/Los_Angeles"),
        schoolIDs = mapOf(1 to "acu", 2 to "hopeintl", 3 to "lifepacific", 5 to "ouaz", 7 to "masters", 14 to "benmesa", 17 to "parkgilbert", 18 to "erau", 19 to "soka", 22 to "lasierra"),
        fullMembers = setOf("acu", "benmesa", "erau", "hopeintl", "lasierra", "lifepacific", "masters", "nevadastate", "ouaz", "parkgilbert", "soka"),
        affiliates = emptyMap(),
        affiliateLabel = "Affiliates",
        standingsSports = listOf(Sport.MENS_BASKETBALL, Sport.WOMENS_BASKETBALL, Sport.VOLLEYBALL, Sport.MENS_SOCCER, Sport.WOMENS_SOCCER, Sport.BASEBALL, Sport.SOFTBALL),
        standingsPaths = emptyMap(),
        schoolNames = mapOf("OUAZ" to "ouaz", "Benedictine Mesa" to "benmesa", "Park Gilbert" to "parkgilbert"),
    )

    val kcac = Conference(
        id = "kcac",
        name = "Kansas Collegiate Athletic Conference",
        shortName = "Kansas Collegiate",
        abbreviation = "KCAC",
        host = "kcacsports.com",
        region = "Kansas · Missouri · Oklahoma · Nebraska",
        colorHex = "5B2C83",
        timeZone = ZoneId.of("America/Chicago"),
        schoolIDs = mapOf(1 to "avila", 2 to "bethanyks", 3 to "bethelks", 4 to "friends", 5 to "kwu", 6 to "mcpherson", 7 to "okwu", 8 to "ottawaks", 9 to "swcks", 10 to "sterling", 11 to "tabor", 12 to "stmaryks", 14 to "york", 20 to "evangel", 42 to "okcu", 43 to "txwes", 44 to "wayland", 45 to "ccck"),
        fullMembers = setOf("avila", "bethanyks", "bethelks", "evangel", "friends", "kwu", "mcpherson", "okwu", "ottawaks", "stmaryks", "swcks", "sterling", "tabor", "york"),
        affiliates = emptyMap(),
        affiliateLabel = "Affiliates",
        standingsSports = listOf(Sport.FOOTBALL, Sport.MENS_BASKETBALL, Sport.WOMENS_BASKETBALL, Sport.VOLLEYBALL, Sport.MENS_SOCCER, Sport.WOMENS_SOCCER, Sport.BASEBALL, Sport.SOFTBALL),
        standingsPaths = emptyMap(),
        schoolNames = mapOf("Avila University" to "avila", "Bethany College" to "bethanyks", "Bethel College" to "bethelks", "Evangel University" to "evangel", "Friends University" to "friends", "Kansas Wesleyan University" to "kwu", "McPherson College" to "mcpherson", "Oklahoma Wesleyan University" to "okwu", "Ottawa University" to "ottawaks", "University of Saint Mary" to "stmaryks", "Southwestern College" to "swcks", "Sterling College" to "sterling", "Tabor College" to "tabor", "York University" to "york", "Oklahoma City University" to "okcu", "Texas Wesleyan University" to "txwes", "Wayland Baptist University" to "wayland", "Central Christian College (Kan.)" to "ccck"),
    )

    val midsouth = Conference(
        id = "midsouth",
        name = "Mid-South Conference",
        shortName = "Mid-South",
        abbreviation = "MSC",
        host = "mid-southconference.org",
        region = "Kentucky · Tennessee",
        colorHex = "A6192E",
        timeZone = ZoneId.of("America/Chicago"),
        schoolIDs = mapOf(2 to "betheltn", 3 to "campbellsville", 4 to "cumberlandtn", 5 to "freedhardeman", 6 to "cumberlands", 7 to "georgetownky", 8 to "lindseywilson", 10 to "brewtonparker", 12 to "indianatech", 15 to "life", 17 to "midway", 20 to "riogrande"),
        fullMembers = setOf("betheltn", "campbellsville", "cumberlandtn", "cumberlands", "freedhardeman", "georgetownky", "lindseywilson"),
        affiliates = mapOf("brewtonparker" to setOf(Sport.WOMENS_WRESTLING), "indianatech" to setOf(Sport.WOMENS_WRESTLING), "life" to setOf(Sport.WOMENS_WRESTLING), "lourdes" to setOf(Sport.WOMENS_WRESTLING), "montreat" to setOf(Sport.WOMENS_WRESTLING), "rochesterchristian" to setOf(Sport.WOMENS_WRESTLING), "midway" to setOf(Sport.WRESTLING), "riogrande" to setOf(Sport.WRESTLING, Sport.WOMENS_WRESTLING)),
        affiliateLabel = "Wrestling affiliates",
        standingsSports = listOf(Sport.FOOTBALL, Sport.MENS_BASKETBALL, Sport.WOMENS_BASKETBALL, Sport.VOLLEYBALL, Sport.MENS_SOCCER, Sport.WOMENS_SOCCER, Sport.BASEBALL, Sport.SOFTBALL),
        standingsPaths = emptyMap(),
        schoolNames = mapOf("Bethel University (Tenn.)" to "betheltn", "Campbellsville University (Ky.)" to "campbellsville", "Cumberland University (Tenn.)" to "cumberlandtn", "Freed-Hardeman University (Tenn.)" to "freedhardeman", "University of the Cumberlands (Ky.)" to "cumberlands", "Georgetown College (Ky.)" to "georgetownky", "Lindsey Wilson University (Ky.)" to "lindseywilson", "Brewton-Parker College (Ga.)" to "brewtonparker", "Life University (Ga.)" to "life", "Midway University (Ky.)" to "midway", "Midway (Ky.)" to "midway", "University of Rio Grande (Ohio)" to "riogrande", "Rio Grande (Ohio)" to "riogrande"),
    )

    val riverstates = Conference(
        id = "riverstates",
        name = "River States Conference",
        shortName = "River States",
        abbreviation = "RSC",
        host = "riverstatesconference.com",
        region = "Kentucky · Indiana · Ohio · West Virginia",
        colorHex = "00708A",
        timeZone = ZoneId.of("America/New_York"),
        schoolIDs = mapOf(2 to "brescia", 3 to "iueast", 4 to "iukokomo", 5 to "iucolumbus", 6 to "iusoutheast", 7 to "midway", 11 to "riogrande", 12 to "smwc", 14 to "wvutech", 25 to "kychristian"),
        fullMembers = setOf("brescia", "iucolumbus", "iueast", "iukokomo", "iusoutheast", "kychristian", "midway", "riogrande", "smwc", "wvutech"),
        affiliates = emptyMap(),
        affiliateLabel = "Affiliates",
        standingsSports = listOf(Sport.MENS_BASKETBALL, Sport.WOMENS_BASKETBALL, Sport.VOLLEYBALL, Sport.MENS_SOCCER, Sport.WOMENS_SOCCER, Sport.BASEBALL, Sport.SOFTBALL),
        standingsPaths = mapOf(Sport.WOMENS_BASKETBALL to "wbb", Sport.VOLLEYBALL to "wvb"),
        schoolNames = mapOf("Brescia University" to "brescia", "Indiana University East" to "iueast", "Indiana University Kokomo" to "iukokomo", "Indiana University Columbus" to "iucolumbus", "Indiana University Southeast" to "iusoutheast", "Midway University" to "midway", "University of Rio Grande" to "riogrande", "Saint Mary-of-the-Woods College" to "smwc", "St. Mary-of-the-Woods" to "smwc", "West Virginia University Institute of Technology" to "wvutech", "Kentucky Christian University" to "kychristian"),
    )

    val sooner = Conference(
        id = "sooner",
        name = "Sooner Athletic Conference",
        shortName = "Sooner",
        abbreviation = "SAC",
        host = "soonerathletic.org",
        region = "Oklahoma · Texas · Kansas · Arkansas · Missouri",
        colorHex = "8C1D40",
        timeZone = ZoneId.of("America/Chicago"),
        schoolIDs = mapOf(1 to "ccck", 2 to "jbu", 3 to "langston", 4 to "macu", 5 to "okcu", 6 to "opsu", 7 to "nelson", 8 to "swcu", 9 to "txwes", 10 to "usao", 11 to "wayland", 31 to "lcu", 36 to "ozarks"),
        fullMembers = setOf("ccck", "jbu", "langston", "macu", "nelson", "okcu", "opsu", "ozarks", "usao", "swcu", "txwes", "wayland"),
        affiliates = mapOf("arkbaptist" to setOf(Sport.FOOTBALL), "lcu" to setOf(Sport.FOOTBALL), "ouaz" to setOf(Sport.FOOTBALL), "texascollege" to setOf(Sport.FOOTBALL), "jarvis" to setOf(Sport.WRESTLING, Sport.WOMENS_WRESTLING), "mobap" to setOf(Sport.WOMENS_WRESTLING)),
        affiliateLabel = "Football & wrestling affiliates",
        standingsSports = listOf(Sport.FOOTBALL, Sport.MENS_BASKETBALL, Sport.WOMENS_BASKETBALL, Sport.VOLLEYBALL, Sport.MENS_SOCCER, Sport.WOMENS_SOCCER, Sport.BASEBALL, Sport.SOFTBALL),
        standingsPaths = emptyMap(),
        schoolNames = mapOf("Central Christian (Kan.)" to "ccck", "John Brown (Ark.)" to "jbu", "Langston (Okla.)" to "langston", "Mid-America Christian (Okla.)" to "macu", "Nelson (Texas)" to "nelson", "Panhandle State" to "opsu", "Southwestern Christian (Okla.)" to "swcu", "Science & Arts (Okla.)" to "usao", "Wayland Baptist (Texas)" to "wayland", "College of the Ozarks (Mo.)" to "ozarks", "OUAZ" to "ouaz"),
    )

    val ssac = Conference(
        id = "ssac",
        name = "Southern States Athletic Conference",
        shortName = "Southern States",
        abbreviation = "SSAC",
        host = "ssacsports.com",
        region = "Alabama · Georgia · Louisiana · Mississippi · Tennessee",
        colorHex = "1B365D",
        timeZone = ZoneId.of("America/Chicago"),
        schoolIDs = mapOf(1 to "bluemountain", 2 to "brewtonparker", 3 to "daltonstate", 6 to "loyolano", 9 to "mobile", 10 to "williamcarey", 12 to "faulkner", 18 to "xavierla", 30 to "point", 39 to "life", 46 to "thomasga", 47 to "utsouthern", 49 to "abac", 50 to "andrew", 51 to "wesleyanga", 53 to "stthomasfl", 54 to "keiser", 55 to "ncf", 56 to "southeastern"),
        fullMembers = setOf("abac", "andrew", "bluemountain", "brewtonparker", "daltonstate", "faulkner", "life", "loyolano", "mobile", "point", "thomasga", "utsouthern", "wesleyanga", "williamcarey", "xavierla"),
        affiliates = mapOf("keiser" to setOf(Sport.WRESTLING), "ncf" to setOf(Sport.WRESTLING), "southeastern" to setOf(Sport.WRESTLING), "stthomasfl" to setOf(Sport.WRESTLING)),
        affiliateLabel = "Wrestling affiliates",
        standingsSports = listOf(Sport.MENS_BASKETBALL, Sport.WOMENS_BASKETBALL, Sport.VOLLEYBALL, Sport.MENS_SOCCER, Sport.WOMENS_SOCCER, Sport.BASEBALL, Sport.SOFTBALL),
        standingsPaths = mapOf(Sport.VOLLEYBALL to "vball"),
        schoolNames = mapOf("ABAC" to "abac", "Abraham Baldwin Agricultural College" to "abac", "Andrew College" to "andrew", "Blue Mountain Christian" to "bluemountain", "Brewton-Parker Christian" to "brewtonparker", "Dalton State College" to "daltonstate", "Faulkner University" to "faulkner", "Life University" to "life", "Loyola University" to "loyolano", "University of Mobile" to "mobile", "Point University" to "point", "Thomas University" to "thomasga", "Wesleyan College" to "wesleyanga", "William Carey University" to "williamcarey", "Xavier" to "xavierla", "Xavier University of Louisiana" to "xavierla", "St. Thomas University" to "stthomasfl", "Keiser University" to "keiser", "Southeastern University" to "southeastern"),
    )

    val sun = Conference(
        id = "sun",
        name = "The Sun Conference",
        shortName = "Sun",
        abbreviation = "SUN",
        host = "thesunconference.com",
        region = "Florida · Georgia",
        colorHex = "E87722",
        timeZone = ZoneId.of("America/New_York"),
        schoolIDs = mapOf(3 to "fmu", 4 to "keiser", 6 to "stthomasfl", 7 to "warner", 8 to "webber", 11 to "southeastern", 13 to "avemaria", 17 to "coastalga", 29 to "ncf"),
        fullMembers = setOf("avemaria", "coastalga", "fmu", "keiser", "ncf", "scad", "southeastern", "stthomasfl", "warner", "webber"),
        affiliates = mapOf("brenau" to setOf(Sport.BEACH_VOLLEYBALL), "loyolano" to setOf(Sport.BEACH_VOLLEYBALL), "mobile" to setOf(Sport.BEACH_VOLLEYBALL), "spartanburg" to setOf(Sport.BEACH_VOLLEYBALL), "truett" to setOf(Sport.BEACH_VOLLEYBALL), "williamcarey" to setOf(Sport.BEACH_VOLLEYBALL), "thomasga" to setOf(Sport.FOOTBALL)),
        affiliateLabel = "Beach volleyball & football affiliates",
        standingsSports = listOf(Sport.FOOTBALL, Sport.VOLLEYBALL, Sport.BEACH_VOLLEYBALL, Sport.MENS_BASKETBALL, Sport.WOMENS_BASKETBALL, Sport.MENS_SOCCER, Sport.WOMENS_SOCCER, Sport.BASEBALL, Sport.SOFTBALL),
        standingsPaths = mapOf(Sport.FOOTBALL to "fb", Sport.VOLLEYBALL to "vball", Sport.BEACH_VOLLEYBALL to "beachvolleyball"),
        schoolNames = mapOf("SCAD" to "scad", "St. Thomas" to "stthomasfl", "Webber Int'l" to "webber", "Mobile (Ala.)" to "mobile", "Loyola" to "loyolano", "Thomas" to "thomasga"),
    )

    val aac = Conference(
        id = "aac",
        name = "Appalachian Athletic Conference",
        shortName = "Appalachian",
        abbreviation = "AAC",
        host = "aacsports.com",
        region = "Tennessee · Georgia · Carolinas · Virginia · Kentucky",
        colorHex = "1D4F91",
        timeZone = ZoneId.of("America/New_York"),
        schoolIDs = mapOf(1 to "bluefield", 2 to "brenau", 3 to "bryan", 4 to "ciu", 5 to "columbiasc", 6 to "johnsontn", 7 to "milligan", 8 to "montreat", 9 to "pikeville", 10 to "reinhardt", 11 to "spartanburg", 12 to "tnwesleyan", 13 to "truett", 14 to "unionky"),
        fullMembers = setOf("bluefield", "brenau", "bryan", "ciu", "columbiasc", "johnsontn", "milligan", "montreat", "pikeville", "reinhardt", "spartanburg", "tnwesleyan", "truett", "unionky"),
        affiliates = emptyMap(),
        affiliateLabel = "Affiliates",
        standingsSports = listOf(),
        standingsPaths = emptyMap(),
        schoolNames = mapOf("Bluefield (VA)" to "bluefield", "Brenau (GA)" to "brenau", "Bryan (TN)" to "bryan", "CIU (SC)" to "ciu", "Columbia (SC)" to "columbiasc", "Johnson (TN)" to "johnsontn", "Milligan (TN)" to "milligan", "Montreat (NC)" to "montreat", "Pikeville (KY)" to "pikeville", "Reinhardt (GA)" to "reinhardt", "Spartanburg Methodist" to "spartanburg", "Tennessee Wesleyan" to "tnwesleyan", "Truett McConnell" to "truett", "Union Commonwealth" to "unionky"),
        platform = FeedPlatform.PRESTO,
        prestoSports = listOf(Sport.FOOTBALL, Sport.MENS_BASKETBALL, Sport.WOMENS_BASKETBALL, Sport.VOLLEYBALL, Sport.MENS_SOCCER, Sport.WOMENS_SOCCER, Sport.BASEBALL, Sport.SOFTBALL),
    )

    val amc = Conference(
        id = "amc",
        name = "American Midwest Conference",
        shortName = "American Midwest",
        abbreviation = "AMC",
        host = "amcsportsonline.com",
        region = "Missouri · Arkansas",
        colorHex = "7A1F2B",
        timeZone = ZoneId.of("America/Chicago"),
        schoolIDs = mapOf(1 to "centralbaptist", 2 to "columbiamo", 3 to "cottey", 4 to "crowleysridge", 5 to "hlg", 6 to "harrisstowe", 7 to "mission", 8 to "stephens", 9 to "uhsp", 10 to "williamsbaptist"),
        fullMembers = setOf("centralbaptist", "columbiamo", "cottey", "crowleysridge", "hlg", "harrisstowe", "mission", "stephens", "uhsp", "williamsbaptist"),
        affiliates = emptyMap(),
        affiliateLabel = "Affiliates",
        standingsSports = listOf(),
        standingsPaths = emptyMap(),
        schoolNames = mapOf("Central Baptist" to "centralbaptist", "Columbia" to "columbiamo", "Columbia (MO)" to "columbiamo", "Cottey" to "cottey", "Crowley's Ridge" to "crowleysridge", "Hannibal-LaGrange" to "hlg", "Hannibal-LaGrange (MO)" to "hlg", "Harris-Stowe" to "harrisstowe", "Harris-Stowe (MO)" to "harrisstowe", "Mission" to "mission", "Stephens" to "stephens", "Health Sciences and Pharmacy" to "uhsp", "Williams Baptist" to "williamsbaptist"),
        platform = FeedPlatform.PRESTO,
        prestoSports = listOf(Sport.MENS_BASKETBALL, Sport.WOMENS_BASKETBALL, Sport.VOLLEYBALL, Sport.MENS_SOCCER, Sport.WOMENS_SOCCER, Sport.BASEBALL, Sport.SOFTBALL),
    )

    val calpac = Conference(
        id = "calpac",
        name = "California Pacific Conference",
        shortName = "Cal Pac",
        abbreviation = "CALPAC",
        host = "calpacathletics.com",
        region = "California · New Mexico",
        colorHex = "00629B",
        timeZone = ZoneId.of("America/Los_Angeles"),
        schoolIDs = mapOf(1 to "nnmc", 2 to "pacificunion", 3 to "simpson", 4 to "stanton", 5 to "westcliff"),
        fullMembers = setOf("nnmc", "pacificunion", "simpson", "stanton", "westcliff"),
        affiliates = emptyMap(),
        affiliateLabel = "Affiliates",
        standingsSports = listOf(),
        standingsPaths = emptyMap(),
        schoolNames = mapOf("Northern New Mexico" to "nnmc", "Pacific Union (CA)" to "pacificunion", "Simpson (CA)" to "simpson", "Stanton (CA)" to "stanton", "Westcliff (CA)" to "westcliff"),
        platform = FeedPlatform.PRESTO,
        prestoSports = listOf(Sport.MENS_BASKETBALL, Sport.WOMENS_BASKETBALL, Sport.VOLLEYBALL, Sport.MENS_SOCCER, Sport.WOMENS_SOCCER, Sport.BASEBALL, Sport.SOFTBALL),
    )

    val ccac = Conference(
        id = "ccac",
        name = "Chicagoland Collegiate Athletic Conference",
        shortName = "Chicagoland",
        abbreviation = "CCAC",
        host = "ccacsports.com",
        region = "Illinois · Indiana · Wisconsin",
        colorHex = "4A5D23",
        timeZone = ZoneId.of("America/Chicago"),
        schoolIDs = mapOf(1 to "calumet", 2 to "governorsstate", 3 to "holycross", 4 to "iunorthwest", 5 to "iusb", 6 to "judson", 7 to "mountmary", 8 to "olivet", 9 to "sxu", 10 to "stfrancisil", 11 to "viterbo"),
        fullMembers = setOf("calumet", "governorsstate", "holycross", "iunorthwest", "iusb", "judson", "mountmary", "olivet", "sxu", "stfrancisil", "viterbo"),
        affiliates = emptyMap(),
        affiliateLabel = "Affiliates",
        standingsSports = listOf(),
        standingsPaths = emptyMap(),
        schoolNames = mapOf("Calumet (IN)" to "calumet", "Governors State" to "governorsstate", "Holy Cross" to "holycross", "Indiana Northwest" to "iunorthwest", "Indiana South Bend" to "iusb", "Indiana South Bend (IN)" to "iusb", "Judson (IL)" to "judson", "Mount Mary" to "mountmary", "Olivet Nazarene (IL)" to "olivet", "Saint Xavier (IL)" to "sxu", "St. Francis (IL)" to "stfrancisil", "Viterbo" to "viterbo"),
        platform = FeedPlatform.PRESTO,
        prestoSports = listOf(Sport.MENS_BASKETBALL, Sport.WOMENS_BASKETBALL, Sport.VOLLEYBALL, Sport.MENS_SOCCER, Sport.WOMENS_SOCCER, Sport.BASEBALL, Sport.SOFTBALL),
    )

    val continental = Conference(
        id = "continental",
        name = "Continental Athletic Conference",
        shortName = "Continental",
        abbreviation = "CAC",
        host = "continentalathletics.com",
        region = "Independents from coast to coast",
        colorHex = "3D4F7C",
        timeZone = ZoneId.of("America/New_York"),
        schoolIDs = mapOf(1 to "arkbaptist", 2 to "carolinanc", 3 to "champion", 4 to "fisher", 5 to "floridacollege", 6 to "floridanational", 7 to "ggc", 8 to "gseast", 9 to "haskell", 10 to "hesston", 11 to "morris", 12 to "ussu", 13 to "victoria", 14 to "washadventist"),
        fullMembers = setOf("arkbaptist", "carolinanc", "champion", "fisher", "floridacollege", "floridanational", "ggc", "gseast", "haskell", "hesston", "morris", "ussu", "victoria", "washadventist"),
        affiliates = emptyMap(),
        affiliateLabel = "Affiliates",
        standingsSports = listOf(),
        standingsPaths = emptyMap(),
        schoolNames = mapOf("Arkansas Baptist" to "arkbaptist", "Carolina (N.C.)" to "carolinanc", "Champion Christian College" to "champion", "Fisher (MA)" to "fisher", "Florida College (FL)" to "floridacollege", "Florida National (FL)" to "floridanational", "Georgia Gwinnett" to "ggc", "Georgia Gwinnett College" to "ggc", "Georgia Southern Golden Eagles" to "gseast", "Haskell" to "haskell", "Hesston College" to "hesston", "Morris" to "morris", "United States Sports University" to "ussu", "Victoria" to "victoria", "University of Victoria" to "victoria", "Washington Adventist (MD)" to "washadventist"),
        platform = FeedPlatform.PRESTO,
        prestoSports = listOf(Sport.MENS_BASKETBALL, Sport.WOMENS_BASKETBALL, Sport.VOLLEYBALL, Sport.MENS_SOCCER, Sport.WOMENS_SOCCER, Sport.BASEBALL, Sport.SOFTBALL),
    )

    val crossroads = Conference(
        id = "crossroads",
        name = "Crossroads League",
        shortName = "Crossroads",
        abbreviation = "CL",
        host = "crossroadsleague.com",
        region = "Indiana · Ohio · Michigan",
        colorHex = "B5121B",
        timeZone = ZoneId.of("America/New_York"),
        schoolIDs = mapOf(1 to "bethelin", 2 to "goshen", 3 to "grace", 4 to "huntington", 5 to "iwu", 6 to "marian", 7 to "mvnu", 8 to "sfin", 9 to "springarbor", 10 to "taylor"),
        fullMembers = setOf("bethelin", "goshen", "grace", "huntington", "iwu", "marian", "mvnu", "sfin", "springarbor", "taylor"),
        affiliates = emptyMap(),
        affiliateLabel = "Affiliates",
        standingsSports = listOf(),
        standingsPaths = emptyMap(),
        schoolNames = mapOf("Bethel (IN)" to "bethelin", "Goshen (IN)" to "goshen", "Grace (IN)" to "grace", "Huntington (IN)" to "huntington", "Indiana Wesleyan (IN)" to "iwu", "Marian (IN)" to "marian", "Mount Vernon Nazarene (OH)" to "mvnu", "Saint Francis (Ind.)" to "sfin", "Saint Francis (IN)" to "sfin", "Spring Arbor (MI)" to "springarbor", "Taylor (IN)" to "taylor"),
        platform = FeedPlatform.PRESTO,
        prestoSports = listOf(Sport.FOOTBALL, Sport.MENS_BASKETBALL, Sport.WOMENS_BASKETBALL, Sport.VOLLEYBALL, Sport.MENS_SOCCER, Sport.WOMENS_SOCCER, Sport.BASEBALL, Sport.SOFTBALL),
    )

    val gpac = Conference(
        id = "gpac",
        name = "Great Plains Athletic Conference",
        shortName = "Great Plains",
        abbreviation = "GPAC",
        host = "gpacsports.com",
        region = "Nebraska · Iowa · South Dakota",
        colorHex = "1F3D7C",
        timeZone = ZoneId.of("America/Chicago"),
        schoolIDs = mapOf(1 to "briarcliff", 2 to "csm", 3 to "concordiane", 4 to "doane", 5 to "dordt", 6 to "dwu", 7 to "hastings", 8 to "midland", 9 to "morningside", 10 to "mountmarty", 11 to "nwciowa", 12 to "waldorf"),
        fullMembers = setOf("briarcliff", "csm", "concordiane", "doane", "dordt", "dwu", "hastings", "midland", "morningside", "mountmarty", "nwciowa", "waldorf"),
        affiliates = emptyMap(),
        affiliateLabel = "Affiliates",
        standingsSports = listOf(),
        standingsPaths = emptyMap(),
        schoolNames = mapOf("Briar Cliff (IA)" to "briarcliff", "College of Saint Mary (NE)" to "csm", "Concordia (NE)" to "concordiane", "Doane (NE)" to "doane", "Dordt (IA)" to "dordt", "Dakota Wesleyan (SD)" to "dwu", "Hastings" to "hastings", "Midland" to "midland", "Morningside" to "morningside", "Mount Marty" to "mountmarty", "Northwestern" to "nwciowa", "Northwestern (IA)" to "nwciowa", "Waldorf" to "waldorf"),
        platform = FeedPlatform.PRESTO,
        prestoSports = listOf(Sport.FOOTBALL, Sport.MENS_BASKETBALL, Sport.WOMENS_BASKETBALL, Sport.VOLLEYBALL, Sport.MENS_SOCCER, Sport.WOMENS_SOCCER, Sport.BASEBALL, Sport.SOFTBALL),
    )

    val hbcuac = Conference(
        id = "hbcuac",
        name = "HBCU Athletic Conference",
        shortName = "HBCU",
        abbreviation = "HBCUAC",
        host = "hbcuac.org",
        region = "Texas · Louisiana · Alabama · Mississippi · and more",
        colorHex = "5E2750",
        timeZone = ZoneId.of("America/Chicago"),
        schoolIDs = mapOf(1 to "dillard", 2 to "fisk", 3 to "hustontillotson", 4 to "jarvis", 5 to "oakwood", 6 to "paulquinn", 7 to "philandersmith", 8 to "rust", 9 to "stillman", 10 to "suno", 11 to "talladega", 12 to "tougaloo", 13 to "uvi", 14 to "voorhees", 15 to "wilberforce", 16 to "wiley"),
        fullMembers = setOf("dillard", "fisk", "hustontillotson", "jarvis", "oakwood", "paulquinn", "philandersmith", "rust", "stillman", "suno", "talladega", "tougaloo", "uvi", "voorhees", "wilberforce", "wiley"),
        affiliates = emptyMap(),
        affiliateLabel = "Affiliates",
        standingsSports = listOf(),
        standingsPaths = emptyMap(),
        schoolNames = mapOf("Dillard (LA)" to "dillard", "Fisk (TN)" to "fisk", "Huston-Tillotson" to "hustontillotson", "Jarvis Christian" to "jarvis", "Oakwood (AL)" to "oakwood", "Paul Quinn" to "paulquinn", "Philander Smith (AR)" to "philandersmith", "Rust (MS)" to "rust", "Stillman" to "stillman", "Southern University at New Orleans (LA)" to "suno", "Talladega (AL)" to "talladega", "Tougaloo" to "tougaloo", "Tougaloo (MS)" to "tougaloo", "Virgin Islands" to "uvi", "Voorhees University" to "voorhees", "Wilberforce (OH)" to "wilberforce", "Wiley (TX)" to "wiley"),
        platform = FeedPlatform.PRESTO,
        prestoSports = listOf(Sport.MENS_BASKETBALL, Sport.WOMENS_BASKETBALL, Sport.VOLLEYBALL, Sport.MENS_SOCCER, Sport.WOMENS_SOCCER, Sport.BASEBALL, Sport.SOFTBALL),
    )

    val heart = Conference(
        id = "heart",
        name = "Heart of America Athletic Conference",
        shortName = "Heart of America",
        abbreviation = "HEART",
        host = "heartofamericaconference.com",
        region = "Missouri · Iowa · Kansas · Nebraska",
        colorHex = "C8102E",
        timeZone = ZoneId.of("America/Chicago"),
        schoolIDs = mapOf(1 to "baker", 2 to "benedictineks", 3 to "centralmethodist", 4 to "clarke", 5 to "culverstockton", 6 to "graceland", 7 to "grandview", 8 to "mnu", 9 to "mobap", 10 to "movalley", 11 to "mountmercy", 12 to "parkmo", 13 to "perustate", 14 to "stambrose", 15 to "williampenn", 16 to "williamwoods"),
        fullMembers = setOf("baker", "benedictineks", "centralmethodist", "clarke", "culverstockton", "graceland", "grandview", "mnu", "mobap", "movalley", "mountmercy", "parkmo", "perustate", "stambrose", "williampenn", "williamwoods"),
        affiliates = emptyMap(),
        affiliateLabel = "Affiliates",
        standingsSports = listOf(),
        standingsPaths = emptyMap(),
        schoolNames = mapOf("Baker (KS)" to "baker", "Benedictine (KS)" to "benedictineks", "Central Methodist (MO)" to "centralmethodist", "Clarke (IA)" to "clarke", "Culver-Stockton (MO)" to "culverstockton", "Graceland" to "graceland", "Grand View" to "grandview", "MidAmerica Nazarene" to "mnu", "Missouri Baptist" to "mobap", "Missouri Valley" to "movalley", "Mount Mercy" to "mountmercy", "Park" to "parkmo", "Peru State" to "perustate", "St. Ambrose (IA)" to "stambrose", "William Penn (IA)" to "williampenn", "William Woods (MO)" to "williamwoods"),
        platform = FeedPlatform.PRESTO,
        prestoSports = listOf(Sport.FOOTBALL, Sport.MENS_BASKETBALL, Sport.WOMENS_BASKETBALL, Sport.VOLLEYBALL, Sport.MENS_SOCCER, Sport.WOMENS_SOCCER, Sport.BASEBALL, Sport.SOFTBALL),
    )

    val redriver = Conference(
        id = "redriver",
        name = "Red River Athletic Conference",
        shortName = "Red River",
        abbreviation = "RRAC",
        host = "redriverconference.com",
        region = "Texas · Louisiana · New Mexico",
        colorHex = "9B2335",
        timeZone = ZoneId.of("America/Chicago"),
        schoolIDs = mapOf(1 to "lcu", 2 to "lsua", 3 to "lsus", 4 to "northamerican", 5 to "ollu", 6 to "southwest", 7 to "tamusa", 8 to "tamut", 9 to "tamuv", 10 to "texascollege", 11 to "untdallas"),
        fullMembers = setOf("lcu", "lsua", "lsus", "northamerican", "ollu", "southwest", "tamusa", "tamut", "tamuv", "texascollege", "untdallas"),
        affiliates = emptyMap(),
        affiliateLabel = "Affiliates",
        standingsSports = listOf(),
        standingsPaths = emptyMap(),
        schoolNames = mapOf("Louisiana Christian" to "lcu", "LSU Alexandria" to "lsua", "LSU Shreveport" to "lsus", "North American" to "northamerican", "Our Lady of the Lake" to "ollu", "Southwest" to "southwest", "Texas A&M University- San Antonio" to "tamusa", "Texas A&M  Texarkana" to "tamut", "Texas A&M Texarkana" to "tamut", "A&M-Victoria" to "tamuv", "Texas College" to "texascollege", "UNT Dallas" to "untdallas"),
        platform = FeedPlatform.PRESTO,
        prestoSports = listOf(Sport.MENS_BASKETBALL, Sport.WOMENS_BASKETBALL, Sport.VOLLEYBALL, Sport.MENS_SOCCER, Sport.WOMENS_SOCCER, Sport.BASEBALL, Sport.SOFTBALL),
    )

    val whac = Conference(
        id = "whac",
        name = "Wolverine-Hoosier Athletic Conference",
        shortName = "Wolverine-Hoosier",
        abbreviation = "WHAC",
        host = "whac.net",
        region = "Michigan · Ohio · Indiana",
        colorHex = "00274C",
        timeZone = ZoneId.of("America/Detroit"),
        schoolIDs = mapOf(1 to "aquinas", 2 to "cleary", 3 to "cornerstone", 4 to "defiance", 5 to "indianatech", 6 to "ltu", 7 to "madonna", 8 to "rochesterchristian", 9 to "umd", 10 to "unoh"),
        fullMembers = setOf("aquinas", "cleary", "cornerstone", "defiance", "indianatech", "ltu", "madonna", "rochesterchristian", "umd", "unoh"),
        affiliates = emptyMap(),
        affiliateLabel = "Affiliates",
        standingsSports = listOf(),
        standingsPaths = emptyMap(),
        schoolNames = mapOf("Aquinas (MI)" to "aquinas", "Cleary (MI)" to "cleary", "Cleary (Mich.)" to "cleary", "Cornerstone (MI)" to "cornerstone", "Defiance College (OH)" to "defiance", "Indiana Tech" to "indianatech", "Lawrence Tech" to "ltu", "Madonna" to "madonna", "Rochester Christian (Mich.)" to "rochesterchristian", "Michigan-Dearborn" to "umd", "Northwestern Ohio" to "unoh"),
        platform = FeedPlatform.PRESTO,
        prestoSports = listOf(Sport.FOOTBALL, Sport.MENS_BASKETBALL, Sport.WOMENS_BASKETBALL, Sport.VOLLEYBALL, Sport.MENS_SOCCER, Sport.WOMENS_SOCCER, Sport.BASEBALL, Sport.SOFTBALL),
    )

    /** The generated conferences in wheel order (A–Z by short name). */
    val naia: List<Conference> = listOf(amc, aac, calpac, ccac, continental, crossroads, gpac, gsac, hbcuac, heart, kcac, midsouth, redriver, riverstates, sooner, ssac, sun, whac)
    // END NAIA

    /** Every conference with live data, in wheel order: A–Z by short name. */
    val all = (listOf(frontier, cascade) + naia).sortedWith(compareBy(String.CASE_INSENSITIVE_ORDER) { it.shortName })

    fun byId(id: String?) = all.firstOrNull { it.id == id }
}

/** What this build of the app offers. Keep in step with Swift's Edition
 *  (Shared/Conference.swift).
 *
 *  Store version 1 is the Frontier Conference only. The all-NAIA version
 *  lists every conference here; the conference wheel comes back by itself
 *  once there is more than one. */
object Edition {
    /** All-NAIA edition: every conference with live data. */
    val conferences: List<Conference> = Conferences.all

    /** Bundled sample games fill the screens until live data arrives (handy
     *  for demos). Off for store builds, so nobody ever sees made-up results
     *  for real schools; the screens say "Loading…" or "Couldn't connect". */
    const val SAMPLE_GAMES = false

    /** More than one conference: launch shows the wheel, Home can switch. */
    val picksConference: Boolean get() = conferences.size > 1

    /** The saved conference if this build still offers it, else the first. */
    fun conference(id: String?): Conference =
        conferences.firstOrNull { it.id == id } ?: conferences.firstOrNull { it.id == Conferences.frontier.id } ?: conferences.first()
}
