import Foundation

// MARK: - Conferences
//
// Homestand Live covers small-college conferences one at a time. Each site
// runs on SIDEARM or PrestoSports (FeedPlatform), so the same feeds work for
// every conference on a platform once its schools are mapped.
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
    /// The site's own standings path where it isn't the usual one
    /// (sport.calendarPath), e.g. "vball" or "wbb".
    var standingsPaths: [Sport: String] = [:]
    /// Other names the site uses for a school, in standings tables or feed
    /// titles ("Webber Int'l", "Bethel University (Tenn.)") → app school id.
    var schoolNames: [String: String] = [:]
    /// Which site platform serves the feeds.
    var platform: FeedPlatform = .sidearm
    /// PrestoSports only: the sports with an iCalendar schedule feed.
    var prestoSports: [Sport] = []

    var baseURL: URL { URL(string: "https://\(host)")! }

    /// The site's news RSS.
    var newsURL: URL {
        switch platform {
        case .sidearm: return baseURL.appending(path: "rss.aspx")
        case .presto: return URL(string: "https://\(host)/landing/headlines-featured?feed=rss_2.0")!
        }
    }

    /// standings.aspx?path= for a sport on this conference's site.
    func standingsPath(for sport: Sport) -> String? { standingsPaths[sport] ?? sport.calendarPath }

    /// The app school id for another name the site uses, in any case.
    func schoolID(named name: String) -> String? {
        let key = name.trimmingCharacters(in: .whitespaces).lowercased()
        return schoolNames.first { $0.key.lowercased() == key }?.value
    }

    static func == (a: Conference, b: Conference) -> Bool { a.id == b.id }
    func hash(into hasher: inout Hasher) { hasher.combine(id) }
}

/// The site platforms whose feeds the apps read.
enum FeedPlatform {
    /// SIDEARM: one calendar JSON for every sport, standings pages, rss.aspx.
    case sidearm
    /// PrestoSports: one iCalendar feed per sport (PrestoCalendar), the
    /// headlines RSS, no standings yet.
    case presto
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

    // The rest of the NAIA's conferences, from tools/naia/data.mjs.
    // BEGIN NAIA (generated by tools/naia/generate.mjs; edit tools/naia/data.mjs)
    static let gsac = Conference(
        id: "gsac",
        name: "Great Southwest Athletic Conference",
        shortName: "Great Southwest",
        abbreviation: "GSAC",
        host: "gsacsports.org",
        region: "California · Arizona · Nevada",
        colorHex: "9E3A26",
        timeZone: TimeZone(identifier: "America/Los_Angeles")!,
        schoolIDs: [1: "acu", 2: "hopeintl", 3: "lifepacific", 5: "ouaz", 7: "masters", 14: "benmesa", 17: "parkgilbert", 18: "erau", 19: "soka", 22: "lasierra"],
        fullMembers: ["acu", "benmesa", "erau", "hopeintl", "lasierra", "lifepacific", "masters", "nevadastate", "ouaz", "parkgilbert", "soka"],
        affiliates: [:],
        affiliateLabel: "Affiliates",
        standingsSports: [.mensBasketball, .womensBasketball, .volleyball, .mensSoccer, .womensSoccer, .baseball, .softball],
        standingsPaths: [:],
        schoolNames: ["OUAZ": "ouaz", "Benedictine Mesa": "benmesa", "Park Gilbert": "parkgilbert"]
    )

    static let kcac = Conference(
        id: "kcac",
        name: "Kansas Collegiate Athletic Conference",
        shortName: "Kansas Collegiate",
        abbreviation: "KCAC",
        host: "kcacsports.com",
        region: "Kansas · Missouri · Oklahoma · Nebraska",
        colorHex: "5B2C83",
        timeZone: TimeZone(identifier: "America/Chicago")!,
        schoolIDs: [1: "avila", 2: "bethanyks", 3: "bethelks", 4: "friends", 5: "kwu", 6: "mcpherson", 7: "okwu", 8: "ottawaks", 9: "swcks", 10: "sterling", 11: "tabor", 12: "stmaryks", 14: "york", 20: "evangel", 42: "okcu", 43: "txwes", 44: "wayland", 45: "ccck"],
        fullMembers: ["avila", "bethanyks", "bethelks", "evangel", "friends", "kwu", "mcpherson", "okwu", "ottawaks", "stmaryks", "swcks", "sterling", "tabor", "york"],
        affiliates: [:],
        affiliateLabel: "Affiliates",
        standingsSports: [.football, .mensBasketball, .womensBasketball, .volleyball, .mensSoccer, .womensSoccer, .baseball, .softball],
        standingsPaths: [:],
        schoolNames: ["Avila University": "avila", "Bethany College": "bethanyks", "Bethel College": "bethelks", "Evangel University": "evangel", "Friends University": "friends", "Kansas Wesleyan University": "kwu", "McPherson College": "mcpherson", "Oklahoma Wesleyan University": "okwu", "Ottawa University": "ottawaks", "University of Saint Mary": "stmaryks", "Southwestern College": "swcks", "Sterling College": "sterling", "Tabor College": "tabor", "York University": "york", "Oklahoma City University": "okcu", "Texas Wesleyan University": "txwes", "Wayland Baptist University": "wayland", "Central Christian College (Kan.)": "ccck"]
    )

    static let midsouth = Conference(
        id: "midsouth",
        name: "Mid-South Conference",
        shortName: "Mid-South",
        abbreviation: "MSC",
        host: "mid-southconference.org",
        region: "Kentucky · Tennessee",
        colorHex: "A6192E",
        timeZone: TimeZone(identifier: "America/Chicago")!,
        schoolIDs: [2: "betheltn", 3: "campbellsville", 4: "cumberlandtn", 5: "freedhardeman", 6: "cumberlands", 7: "georgetownky", 8: "lindseywilson", 10: "brewtonparker", 12: "indianatech", 15: "life", 17: "midway", 20: "riogrande"],
        fullMembers: ["betheltn", "campbellsville", "cumberlandtn", "cumberlands", "freedhardeman", "georgetownky", "lindseywilson"],
        affiliates: ["brewtonparker": [.womensWrestling], "indianatech": [.womensWrestling], "life": [.womensWrestling], "lourdes": [.womensWrestling], "montreat": [.womensWrestling], "rochesterchristian": [.womensWrestling], "midway": [.wrestling], "riogrande": [.wrestling, .womensWrestling]],
        affiliateLabel: "Wrestling affiliates",
        standingsSports: [.football, .mensBasketball, .womensBasketball, .volleyball, .mensSoccer, .womensSoccer, .baseball, .softball],
        standingsPaths: [:],
        schoolNames: ["Bethel University (Tenn.)": "betheltn", "Campbellsville University (Ky.)": "campbellsville", "Cumberland University (Tenn.)": "cumberlandtn", "Freed-Hardeman University (Tenn.)": "freedhardeman", "University of the Cumberlands (Ky.)": "cumberlands", "Georgetown College (Ky.)": "georgetownky", "Lindsey Wilson University (Ky.)": "lindseywilson", "Brewton-Parker College (Ga.)": "brewtonparker", "Life University (Ga.)": "life", "Midway University (Ky.)": "midway", "Midway (Ky.)": "midway", "University of Rio Grande (Ohio)": "riogrande", "Rio Grande (Ohio)": "riogrande"]
    )

    static let riverstates = Conference(
        id: "riverstates",
        name: "River States Conference",
        shortName: "River States",
        abbreviation: "RSC",
        host: "riverstatesconference.com",
        region: "Kentucky · Indiana · Ohio · West Virginia",
        colorHex: "00708A",
        timeZone: TimeZone(identifier: "America/New_York")!,
        schoolIDs: [2: "brescia", 3: "iueast", 4: "iukokomo", 5: "iucolumbus", 6: "iusoutheast", 7: "midway", 11: "riogrande", 12: "smwc", 14: "wvutech", 25: "kychristian"],
        fullMembers: ["brescia", "iucolumbus", "iueast", "iukokomo", "iusoutheast", "kychristian", "midway", "riogrande", "smwc", "wvutech"],
        affiliates: [:],
        affiliateLabel: "Affiliates",
        standingsSports: [.mensBasketball, .womensBasketball, .volleyball, .mensSoccer, .womensSoccer, .baseball, .softball],
        standingsPaths: [.womensBasketball: "wbb", .volleyball: "wvb"],
        schoolNames: ["Brescia University": "brescia", "Indiana University East": "iueast", "Indiana University Kokomo": "iukokomo", "Indiana University Columbus": "iucolumbus", "Indiana University Southeast": "iusoutheast", "Midway University": "midway", "University of Rio Grande": "riogrande", "Saint Mary-of-the-Woods College": "smwc", "St. Mary-of-the-Woods": "smwc", "West Virginia University Institute of Technology": "wvutech", "Kentucky Christian University": "kychristian"]
    )

    static let sooner = Conference(
        id: "sooner",
        name: "Sooner Athletic Conference",
        shortName: "Sooner",
        abbreviation: "SAC",
        host: "soonerathletic.org",
        region: "Oklahoma · Texas · Kansas · Arkansas · Missouri",
        colorHex: "8C1D40",
        timeZone: TimeZone(identifier: "America/Chicago")!,
        schoolIDs: [1: "ccck", 2: "jbu", 3: "langston", 4: "macu", 5: "okcu", 6: "opsu", 7: "nelson", 8: "swcu", 9: "txwes", 10: "usao", 11: "wayland", 31: "lcu", 36: "ozarks"],
        fullMembers: ["ccck", "jbu", "langston", "macu", "nelson", "okcu", "opsu", "ozarks", "usao", "swcu", "txwes", "wayland"],
        affiliates: ["arkbaptist": [.football], "lcu": [.football], "ouaz": [.football], "texascollege": [.football], "jarvis": [.wrestling, .womensWrestling], "mobap": [.womensWrestling]],
        affiliateLabel: "Football & wrestling affiliates",
        standingsSports: [.football, .mensBasketball, .womensBasketball, .volleyball, .mensSoccer, .womensSoccer, .baseball, .softball],
        standingsPaths: [:],
        schoolNames: ["Central Christian (Kan.)": "ccck", "John Brown (Ark.)": "jbu", "Langston (Okla.)": "langston", "Mid-America Christian (Okla.)": "macu", "Nelson (Texas)": "nelson", "Panhandle State": "opsu", "Southwestern Christian (Okla.)": "swcu", "Science & Arts (Okla.)": "usao", "Wayland Baptist (Texas)": "wayland", "College of the Ozarks (Mo.)": "ozarks", "OUAZ": "ouaz"]
    )

    static let ssac = Conference(
        id: "ssac",
        name: "Southern States Athletic Conference",
        shortName: "Southern States",
        abbreviation: "SSAC",
        host: "ssacsports.com",
        region: "Alabama · Georgia · Louisiana · Mississippi · Tennessee",
        colorHex: "1B365D",
        timeZone: TimeZone(identifier: "America/Chicago")!,
        schoolIDs: [1: "bluemountain", 2: "brewtonparker", 3: "daltonstate", 6: "loyolano", 9: "mobile", 10: "williamcarey", 12: "faulkner", 18: "xavierla", 30: "point", 39: "life", 46: "thomasga", 47: "utsouthern", 49: "abac", 50: "andrew", 51: "wesleyanga", 53: "stthomasfl", 54: "keiser", 55: "ncf", 56: "southeastern"],
        fullMembers: ["abac", "andrew", "bluemountain", "brewtonparker", "daltonstate", "faulkner", "life", "loyolano", "mobile", "point", "thomasga", "utsouthern", "wesleyanga", "williamcarey", "xavierla"],
        affiliates: ["keiser": [.wrestling], "ncf": [.wrestling], "southeastern": [.wrestling], "stthomasfl": [.wrestling]],
        affiliateLabel: "Wrestling affiliates",
        standingsSports: [.mensBasketball, .womensBasketball, .volleyball, .mensSoccer, .womensSoccer, .baseball, .softball],
        standingsPaths: [.volleyball: "vball"],
        schoolNames: ["ABAC": "abac", "Abraham Baldwin Agricultural College": "abac", "Andrew College": "andrew", "Blue Mountain Christian": "bluemountain", "Brewton-Parker Christian": "brewtonparker", "Dalton State College": "daltonstate", "Faulkner University": "faulkner", "Life University": "life", "Loyola University": "loyolano", "University of Mobile": "mobile", "Point University": "point", "Thomas University": "thomasga", "Wesleyan College": "wesleyanga", "William Carey University": "williamcarey", "Xavier": "xavierla", "Xavier University of Louisiana": "xavierla", "St. Thomas University": "stthomasfl", "Keiser University": "keiser", "Southeastern University": "southeastern"]
    )

    static let sun = Conference(
        id: "sun",
        name: "The Sun Conference",
        shortName: "Sun",
        abbreviation: "SUN",
        host: "thesunconference.com",
        region: "Florida · Georgia",
        colorHex: "E87722",
        timeZone: TimeZone(identifier: "America/New_York")!,
        schoolIDs: [3: "fmu", 4: "keiser", 6: "stthomasfl", 7: "warner", 8: "webber", 11: "southeastern", 13: "avemaria", 17: "coastalga", 29: "ncf"],
        fullMembers: ["avemaria", "coastalga", "fmu", "keiser", "ncf", "scad", "southeastern", "stthomasfl", "warner", "webber"],
        affiliates: ["brenau": [.beachVolleyball], "loyolano": [.beachVolleyball], "mobile": [.beachVolleyball], "spartanburg": [.beachVolleyball], "truett": [.beachVolleyball], "williamcarey": [.beachVolleyball], "thomasga": [.football]],
        affiliateLabel: "Beach volleyball & football affiliates",
        standingsSports: [.football, .volleyball, .beachVolleyball, .mensBasketball, .womensBasketball, .mensSoccer, .womensSoccer, .baseball, .softball],
        standingsPaths: [.football: "fb", .volleyball: "vball", .beachVolleyball: "beachvolleyball"],
        schoolNames: ["SCAD": "scad", "St. Thomas": "stthomasfl", "Webber Int'l": "webber", "Mobile (Ala.)": "mobile", "Loyola": "loyolano", "Thomas": "thomasga"]
    )

    static let aac = Conference(
        id: "aac",
        name: "Appalachian Athletic Conference",
        shortName: "Appalachian",
        abbreviation: "AAC",
        host: "aacsports.com",
        region: "Tennessee · Georgia · Carolinas · Virginia · Kentucky",
        colorHex: "1D4F91",
        timeZone: TimeZone(identifier: "America/New_York")!,
        schoolIDs: [1: "bluefield", 2: "brenau", 3: "bryan", 4: "ciu", 5: "columbiasc", 6: "johnsontn", 7: "milligan", 8: "montreat", 9: "pikeville", 10: "reinhardt", 11: "spartanburg", 12: "tnwesleyan", 13: "truett", 14: "unionky"],
        fullMembers: ["bluefield", "brenau", "bryan", "ciu", "columbiasc", "johnsontn", "milligan", "montreat", "pikeville", "reinhardt", "spartanburg", "tnwesleyan", "truett", "unionky"],
        affiliates: [:],
        affiliateLabel: "Affiliates",
        standingsSports: [],
        standingsPaths: [:],
        schoolNames: ["Bluefield (VA)": "bluefield", "Brenau (GA)": "brenau", "Bryan (TN)": "bryan", "CIU (SC)": "ciu", "Columbia (SC)": "columbiasc", "Johnson (TN)": "johnsontn", "Milligan (TN)": "milligan", "Montreat (NC)": "montreat", "Pikeville (KY)": "pikeville", "Reinhardt (GA)": "reinhardt", "Spartanburg Methodist": "spartanburg", "Tennessee Wesleyan": "tnwesleyan", "Truett McConnell": "truett", "Union Commonwealth": "unionky"],
        platform: .presto,
        prestoSports: [.football, .mensBasketball, .womensBasketball, .volleyball, .mensSoccer, .womensSoccer, .baseball, .softball]
    )

    static let amc = Conference(
        id: "amc",
        name: "American Midwest Conference",
        shortName: "American Midwest",
        abbreviation: "AMC",
        host: "amcsportsonline.com",
        region: "Missouri · Arkansas",
        colorHex: "7A1F2B",
        timeZone: TimeZone(identifier: "America/Chicago")!,
        schoolIDs: [1: "centralbaptist", 2: "columbiamo", 3: "cottey", 4: "crowleysridge", 5: "hlg", 6: "harrisstowe", 7: "mission", 8: "stephens", 9: "uhsp", 10: "williamsbaptist"],
        fullMembers: ["centralbaptist", "columbiamo", "cottey", "crowleysridge", "hlg", "harrisstowe", "mission", "stephens", "uhsp", "williamsbaptist"],
        affiliates: [:],
        affiliateLabel: "Affiliates",
        standingsSports: [],
        standingsPaths: [:],
        schoolNames: ["Central Baptist": "centralbaptist", "Columbia": "columbiamo", "Columbia (MO)": "columbiamo", "Cottey": "cottey", "Crowley's Ridge": "crowleysridge", "Hannibal-LaGrange": "hlg", "Hannibal-LaGrange (MO)": "hlg", "Harris-Stowe": "harrisstowe", "Harris-Stowe (MO)": "harrisstowe", "Mission": "mission", "Stephens": "stephens", "Health Sciences and Pharmacy": "uhsp", "Williams Baptist": "williamsbaptist"],
        platform: .presto,
        prestoSports: [.mensBasketball, .womensBasketball, .volleyball, .mensSoccer, .womensSoccer, .baseball, .softball]
    )

    static let calpac = Conference(
        id: "calpac",
        name: "California Pacific Conference",
        shortName: "Cal Pac",
        abbreviation: "CALPAC",
        host: "calpacathletics.com",
        region: "California · New Mexico",
        colorHex: "00629B",
        timeZone: TimeZone(identifier: "America/Los_Angeles")!,
        schoolIDs: [1: "nnmc", 2: "pacificunion", 3: "simpson", 4: "stanton", 5: "westcliff"],
        fullMembers: ["nnmc", "pacificunion", "simpson", "stanton", "westcliff"],
        affiliates: [:],
        affiliateLabel: "Affiliates",
        standingsSports: [],
        standingsPaths: [:],
        schoolNames: ["Northern New Mexico": "nnmc", "Pacific Union (CA)": "pacificunion", "Simpson (CA)": "simpson", "Stanton (CA)": "stanton", "Westcliff (CA)": "westcliff"],
        platform: .presto,
        prestoSports: [.mensBasketball, .womensBasketball, .volleyball, .mensSoccer, .womensSoccer, .baseball, .softball]
    )

    static let ccac = Conference(
        id: "ccac",
        name: "Chicagoland Collegiate Athletic Conference",
        shortName: "Chicagoland",
        abbreviation: "CCAC",
        host: "ccacsports.com",
        region: "Illinois · Indiana · Wisconsin",
        colorHex: "4A5D23",
        timeZone: TimeZone(identifier: "America/Chicago")!,
        schoolIDs: [1: "calumet", 2: "governorsstate", 3: "holycross", 4: "iunorthwest", 5: "iusb", 6: "judson", 7: "mountmary", 8: "olivet", 9: "sxu", 10: "stfrancisil", 11: "viterbo"],
        fullMembers: ["calumet", "governorsstate", "holycross", "iunorthwest", "iusb", "judson", "mountmary", "olivet", "sxu", "stfrancisil", "viterbo"],
        affiliates: [:],
        affiliateLabel: "Affiliates",
        standingsSports: [],
        standingsPaths: [:],
        schoolNames: ["Calumet (IN)": "calumet", "Governors State": "governorsstate", "Holy Cross": "holycross", "Indiana Northwest": "iunorthwest", "Indiana South Bend": "iusb", "Indiana South Bend (IN)": "iusb", "Judson (IL)": "judson", "Mount Mary": "mountmary", "Olivet Nazarene (IL)": "olivet", "Saint Xavier (IL)": "sxu", "St. Francis (IL)": "stfrancisil", "Viterbo": "viterbo"],
        platform: .presto,
        prestoSports: [.mensBasketball, .womensBasketball, .volleyball, .mensSoccer, .womensSoccer, .baseball, .softball]
    )

    static let continental = Conference(
        id: "continental",
        name: "Continental Athletic Conference",
        shortName: "Continental",
        abbreviation: "CAC",
        host: "continentalathletics.com",
        region: "Independents from coast to coast",
        colorHex: "3D4F7C",
        timeZone: TimeZone(identifier: "America/New_York")!,
        schoolIDs: [1: "arkbaptist", 2: "carolinanc", 3: "champion", 4: "fisher", 5: "floridacollege", 6: "floridanational", 7: "ggc", 8: "gseast", 9: "haskell", 10: "hesston", 11: "morris", 12: "ussu", 13: "victoria", 14: "washadventist"],
        fullMembers: ["arkbaptist", "carolinanc", "champion", "fisher", "floridacollege", "floridanational", "ggc", "gseast", "haskell", "hesston", "morris", "ussu", "victoria", "washadventist"],
        affiliates: [:],
        affiliateLabel: "Affiliates",
        standingsSports: [],
        standingsPaths: [:],
        schoolNames: ["Arkansas Baptist": "arkbaptist", "Carolina (N.C.)": "carolinanc", "Champion Christian College": "champion", "Fisher (MA)": "fisher", "Florida College (FL)": "floridacollege", "Florida National (FL)": "floridanational", "Georgia Gwinnett": "ggc", "Georgia Gwinnett College": "ggc", "Georgia Southern Golden Eagles": "gseast", "Haskell": "haskell", "Hesston College": "hesston", "Morris": "morris", "United States Sports University": "ussu", "Victoria": "victoria", "University of Victoria": "victoria", "Washington Adventist (MD)": "washadventist"],
        platform: .presto,
        prestoSports: [.mensBasketball, .womensBasketball, .volleyball, .mensSoccer, .womensSoccer, .baseball, .softball]
    )

    static let crossroads = Conference(
        id: "crossroads",
        name: "Crossroads League",
        shortName: "Crossroads",
        abbreviation: "CL",
        host: "crossroadsleague.com",
        region: "Indiana · Ohio · Michigan",
        colorHex: "B5121B",
        timeZone: TimeZone(identifier: "America/New_York")!,
        schoolIDs: [1: "bethelin", 2: "goshen", 3: "grace", 4: "huntington", 5: "iwu", 6: "marian", 7: "mvnu", 8: "sfin", 9: "springarbor", 10: "taylor"],
        fullMembers: ["bethelin", "goshen", "grace", "huntington", "iwu", "marian", "mvnu", "sfin", "springarbor", "taylor"],
        affiliates: [:],
        affiliateLabel: "Affiliates",
        standingsSports: [],
        standingsPaths: [:],
        schoolNames: ["Bethel (IN)": "bethelin", "Goshen (IN)": "goshen", "Grace (IN)": "grace", "Huntington (IN)": "huntington", "Indiana Wesleyan (IN)": "iwu", "Marian (IN)": "marian", "Mount Vernon Nazarene (OH)": "mvnu", "Saint Francis (Ind.)": "sfin", "Saint Francis (IN)": "sfin", "Spring Arbor (MI)": "springarbor", "Taylor (IN)": "taylor"],
        platform: .presto,
        prestoSports: [.football, .mensBasketball, .womensBasketball, .volleyball, .mensSoccer, .womensSoccer, .baseball, .softball]
    )

    static let gpac = Conference(
        id: "gpac",
        name: "Great Plains Athletic Conference",
        shortName: "Great Plains",
        abbreviation: "GPAC",
        host: "gpacsports.com",
        region: "Nebraska · Iowa · South Dakota",
        colorHex: "1F3D7C",
        timeZone: TimeZone(identifier: "America/Chicago")!,
        schoolIDs: [1: "briarcliff", 2: "csm", 3: "concordiane", 4: "doane", 5: "dordt", 6: "dwu", 7: "hastings", 8: "midland", 9: "morningside", 10: "mountmarty", 11: "nwciowa", 12: "waldorf"],
        fullMembers: ["briarcliff", "csm", "concordiane", "doane", "dordt", "dwu", "hastings", "midland", "morningside", "mountmarty", "nwciowa", "waldorf"],
        affiliates: [:],
        affiliateLabel: "Affiliates",
        standingsSports: [],
        standingsPaths: [:],
        schoolNames: ["Briar Cliff (IA)": "briarcliff", "College of Saint Mary (NE)": "csm", "Concordia (NE)": "concordiane", "Doane (NE)": "doane", "Dordt (IA)": "dordt", "Dakota Wesleyan (SD)": "dwu", "Hastings": "hastings", "Midland": "midland", "Morningside": "morningside", "Mount Marty": "mountmarty", "Northwestern": "nwciowa", "Northwestern (IA)": "nwciowa", "Waldorf": "waldorf"],
        platform: .presto,
        prestoSports: [.football, .mensBasketball, .womensBasketball, .volleyball, .mensSoccer, .womensSoccer, .baseball, .softball]
    )

    static let hbcuac = Conference(
        id: "hbcuac",
        name: "HBCU Athletic Conference",
        shortName: "HBCU",
        abbreviation: "HBCUAC",
        host: "hbcuac.org",
        region: "Texas · Louisiana · Alabama · Mississippi · and more",
        colorHex: "5E2750",
        timeZone: TimeZone(identifier: "America/Chicago")!,
        schoolIDs: [1: "dillard", 2: "fisk", 3: "hustontillotson", 4: "jarvis", 5: "oakwood", 6: "paulquinn", 7: "philandersmith", 8: "rust", 9: "stillman", 10: "suno", 11: "talladega", 12: "tougaloo", 13: "uvi", 14: "voorhees", 15: "wilberforce", 16: "wiley"],
        fullMembers: ["dillard", "fisk", "hustontillotson", "jarvis", "oakwood", "paulquinn", "philandersmith", "rust", "stillman", "suno", "talladega", "tougaloo", "uvi", "voorhees", "wilberforce", "wiley"],
        affiliates: [:],
        affiliateLabel: "Affiliates",
        standingsSports: [],
        standingsPaths: [:],
        schoolNames: ["Dillard (LA)": "dillard", "Fisk (TN)": "fisk", "Huston-Tillotson": "hustontillotson", "Jarvis Christian": "jarvis", "Oakwood (AL)": "oakwood", "Paul Quinn": "paulquinn", "Philander Smith (AR)": "philandersmith", "Rust (MS)": "rust", "Stillman": "stillman", "Southern University at New Orleans (LA)": "suno", "Talladega (AL)": "talladega", "Tougaloo": "tougaloo", "Tougaloo (MS)": "tougaloo", "Virgin Islands": "uvi", "Voorhees University": "voorhees", "Wilberforce (OH)": "wilberforce", "Wiley (TX)": "wiley"],
        platform: .presto,
        prestoSports: [.mensBasketball, .womensBasketball, .volleyball, .mensSoccer, .womensSoccer, .baseball, .softball]
    )

    static let heart = Conference(
        id: "heart",
        name: "Heart of America Athletic Conference",
        shortName: "Heart of America",
        abbreviation: "HEART",
        host: "heartofamericaconference.com",
        region: "Missouri · Iowa · Kansas · Nebraska",
        colorHex: "C8102E",
        timeZone: TimeZone(identifier: "America/Chicago")!,
        schoolIDs: [1: "baker", 2: "benedictineks", 3: "centralmethodist", 4: "clarke", 5: "culverstockton", 6: "graceland", 7: "grandview", 8: "mnu", 9: "mobap", 10: "movalley", 11: "mountmercy", 12: "parkmo", 13: "perustate", 14: "stambrose", 15: "williampenn", 16: "williamwoods"],
        fullMembers: ["baker", "benedictineks", "centralmethodist", "clarke", "culverstockton", "graceland", "grandview", "mnu", "mobap", "movalley", "mountmercy", "parkmo", "perustate", "stambrose", "williampenn", "williamwoods"],
        affiliates: [:],
        affiliateLabel: "Affiliates",
        standingsSports: [],
        standingsPaths: [:],
        schoolNames: ["Baker (KS)": "baker", "Benedictine (KS)": "benedictineks", "Central Methodist (MO)": "centralmethodist", "Clarke (IA)": "clarke", "Culver-Stockton (MO)": "culverstockton", "Graceland": "graceland", "Grand View": "grandview", "MidAmerica Nazarene": "mnu", "Missouri Baptist": "mobap", "Missouri Valley": "movalley", "Mount Mercy": "mountmercy", "Park": "parkmo", "Peru State": "perustate", "St. Ambrose (IA)": "stambrose", "William Penn (IA)": "williampenn", "William Woods (MO)": "williamwoods"],
        platform: .presto,
        prestoSports: [.football, .mensBasketball, .womensBasketball, .volleyball, .mensSoccer, .womensSoccer, .baseball, .softball]
    )

    static let redriver = Conference(
        id: "redriver",
        name: "Red River Athletic Conference",
        shortName: "Red River",
        abbreviation: "RRAC",
        host: "redriverconference.com",
        region: "Texas · Louisiana · New Mexico",
        colorHex: "9B2335",
        timeZone: TimeZone(identifier: "America/Chicago")!,
        schoolIDs: [1: "lcu", 2: "lsua", 3: "lsus", 4: "northamerican", 5: "ollu", 6: "southwest", 7: "tamusa", 8: "tamut", 9: "tamuv", 10: "texascollege", 11: "untdallas"],
        fullMembers: ["lcu", "lsua", "lsus", "northamerican", "ollu", "southwest", "tamusa", "tamut", "tamuv", "texascollege", "untdallas"],
        affiliates: [:],
        affiliateLabel: "Affiliates",
        standingsSports: [],
        standingsPaths: [:],
        schoolNames: ["Louisiana Christian": "lcu", "LSU Alexandria": "lsua", "LSU Shreveport": "lsus", "North American": "northamerican", "Our Lady of the Lake": "ollu", "Southwest": "southwest", "Texas A&M University- San Antonio": "tamusa", "Texas A&M  Texarkana": "tamut", "Texas A&M Texarkana": "tamut", "A&M-Victoria": "tamuv", "Texas College": "texascollege", "UNT Dallas": "untdallas"],
        platform: .presto,
        prestoSports: [.mensBasketball, .womensBasketball, .volleyball, .mensSoccer, .womensSoccer, .baseball, .softball]
    )

    static let whac = Conference(
        id: "whac",
        name: "Wolverine-Hoosier Athletic Conference",
        shortName: "Wolverine-Hoosier",
        abbreviation: "WHAC",
        host: "whac.net",
        region: "Michigan · Ohio · Indiana",
        colorHex: "00274C",
        timeZone: TimeZone(identifier: "America/Detroit")!,
        schoolIDs: [1: "aquinas", 2: "cleary", 3: "cornerstone", 4: "defiance", 5: "indianatech", 6: "ltu", 7: "madonna", 8: "rochesterchristian", 9: "umd", 10: "unoh"],
        fullMembers: ["aquinas", "cleary", "cornerstone", "defiance", "indianatech", "ltu", "madonna", "rochesterchristian", "umd", "unoh"],
        affiliates: [:],
        affiliateLabel: "Affiliates",
        standingsSports: [],
        standingsPaths: [:],
        schoolNames: ["Aquinas (MI)": "aquinas", "Cleary (MI)": "cleary", "Cleary (Mich.)": "cleary", "Cornerstone (MI)": "cornerstone", "Defiance College (OH)": "defiance", "Indiana Tech": "indianatech", "Lawrence Tech": "ltu", "Madonna": "madonna", "Rochester Christian (Mich.)": "rochesterchristian", "Michigan-Dearborn": "umd", "Northwestern Ohio": "unoh"],
        platform: .presto,
        prestoSports: [.football, .mensBasketball, .womensBasketball, .volleyball, .mensSoccer, .womensSoccer, .baseball, .softball]
    )

    /// The generated conferences in wheel order (A–Z by short name).
    static let naia: [Conference] = [amc, aac, calpac, ccac, continental, crossroads, gpac, gsac, hbcuac, heart, kcac, midsouth, redriver, riverstates, sooner, ssac, sun, whac]
    // END NAIA

    /// Every conference with live data, in wheel order: A–Z by short name.
    static let all: [Conference] = ([frontier, cascade] + naia).sorted {
        $0.shortName.localizedCaseInsensitiveCompare($1.shortName) == .orderedAscending
    }

    static func byID(_ id: String?) -> Conference? { all.first { $0.id == id } }

    /// True for a link on a covered SIDEARM conference site, whose box
    /// scores the apps read (PrestoSports box scores are web pages).
    static func isConferenceSite(_ url: URL) -> Bool {
        guard let host = url.host else { return false }
        return all.contains { $0.platform == .sidearm && host.hasSuffix($0.host) }
    }
}

/// What this build of the app offers. Keep in step with Android's Edition
/// (model/Conference.kt).
///
/// Store version 1 is the Frontier Conference only. The all-NAIA version
/// lists every conference here; the conference wheel comes back by itself
/// once there is more than one.
enum Edition {
    /// All-NAIA edition: every conference with live data.
    static let conferences: [Conference] = Conferences.all

    /// Bundled sample games fill the screens until live data arrives (handy
    /// for demos). Off for store builds, so nobody ever sees made-up results
    /// for real schools; the screens say "Loading…" or "Couldn't connect".
    static let sampleGames = false

    /// More than one conference: launch shows the wheel, Home can switch.
    static var picksConference: Bool { conferences.count > 1 }

    /// The saved conference if this build still offers it, else the first.
    static func conference(_ id: String?) -> Conference {
        conferences.first { $0.id == id } ?? conferences.first { $0.id == Conferences.frontier.id } ?? conferences[0]
    }
}
