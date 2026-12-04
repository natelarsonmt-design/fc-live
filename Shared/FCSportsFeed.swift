import Foundation

// MARK: - fcsports.org calendar feed models
//
// GET https://fcsports.org/services/responsive-calendar.ashx
//     ?start=yyyy-MM-dd&end=yyyy-MM-dd HH:mm:ss&sport_id=0&school_id=0
// returns an array of school-centric game rows: every row is one Frontier
// school's view of a game. Conference matchups therefore appear twice
// (home + away copies, linked by opp_game_id) and are deduplicated here.

struct FeedGame: Decodable {
    let id: Int
    let date: String?
    let dateUTC: String?
    let time: String?
    let location: String?
    let locationIndicator: String?   // "H" | "A" | "N"
    let isConference: Bool?
    let sport: FeedSport?
    let school: FeedSchool?
    let opponent: FeedSchool?
    let result: FeedResult?
    let media: FeedMedia?
    let oppGameID: Int?
    let type: String?                // "R" regular, "P" postseason, "S" scrimmage/exhibition
    let tournament: FeedTournament?  // e.g. "2026 NAIA Football Championship Series"
    let resultText: String?          // "3rd of 11 Teams", "4th/9", "No Team Score", "TBA", "7:20 p.m."
    let allDay: Bool?

    enum CodingKeys: String, CodingKey {
        case id, date, time, location, sport, school, opponent, result, media, type, tournament
        case resultText = "result_text"
        case allDay = "all_day"
        case dateUTC = "date_utc"
        case locationIndicator = "location_indicator"
        case isConference = "is_conference"
        case oppGameID = "opp_game_id"
    }
}

struct FeedTournament: Decodable {
    let title: String?
    let isChampionship: Bool?

    enum CodingKeys: String, CodingKey {
        case title
        case isChampionship = "is_championship"
    }
}

struct FeedSport: Decodable {
    let shortname: String?
    let title: String?
}

struct FeedSchool: Decodable {
    let id: Int?
    let title: String?
    let abbreviation: String?
    let mascot: String?
    let primaryBackground: String?
    let youtubeUsername: String?
    let image: FeedImage?
    let record: FeedRecord?
    let memberType: String?

    enum CodingKeys: String, CodingKey {
        case id, title, abbreviation, mascot, image, record
        case primaryBackground = "primary_background"
        case youtubeUsername = "youtube_username"
        case memberType = "member_type"
    }
}

struct FeedImage: Decodable {
    let url: String?
}

struct FeedRecord: Decodable {
    let wins: FlexInt?
    let losses: FlexInt?
    let ties: FlexInt?
}

struct FeedResult: Decodable {
    let status: String?
    let teamScore: FlexInt?
    let opponentScore: FlexInt?
    let boxscore: FeedLink?

    enum CodingKeys: String, CodingKey {
        case status, boxscore
        case teamScore = "team_score"
        case opponentScore = "opponent_score"
    }
}

struct FeedLink: Decodable {
    let title: String?
    let url: String?
}

struct FeedMedia: Decodable {
    let tv: String?
    let video: FeedLink?
    let stats: FeedLink?
}

/// Decodes an Int that the feed may serialize as a number, a string, or null.
struct FlexInt: Decodable {
    let value: Int?

    init(_ value: Int?) { self.value = value }

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if let i = try? container.decode(Int.self) {
            value = i
        } else if let s = try? container.decode(String.self) {
            value = Int(s.trimmingCharacters(in: .whitespaces))
        } else {
            value = nil
        }
    }
}

// MARK: - Feed → app model mapping

enum FeedMapper {

    /// Frontier feed school_id → app school id (see Conference.schoolIDs).
    static var memberSchoolIDs: [Int: String] { Conferences.frontier.schoolIDs }

    /// Every sport either conference lists, by SIDEARM shortname.
    static func sport(fromShortname shortname: String?) -> Sport? {
        Sport.from(path: shortname)
    }

    /// A team finish from a meet row's result text ("3rd of 11 Teams",
    /// "4th/9", "T6 of 8", "Women: 5th / Men: 7th", "No Team Score"), or nil
    /// for times and placeholders ("7:20 p.m.", "TBA", "All Day").
    static func placing(_ text: String?) -> String? {
        guard let t = text?.trimmingCharacters(in: .whitespacesAndNewlines), !t.isEmpty else { return nil }
        let ordinal = t.range(of: #"\b\d+(st|nd|rd|th)\b"#, options: [.regularExpression, .caseInsensitive]) != nil
        let ofN = t.range(of: #"^T?\d+\s*(of|/)\s*\d+"#, options: [.regularExpression, .caseInsensitive]) != nil
        if ordinal || ofN || t.caseInsensitiveCompare("No Team Score") == .orderedSame { return t }
        return nil
    }

    /// Sort key for a finish: the first number in it ("3rd of 11" → 3).
    static func placeRank(_ result: String?) -> Int {
        guard let result, let r = result.range(of: #"\d+"#, options: .regularExpression) else { return 999 }
        return Int(result[r]) ?? 999
    }

    /// A row that is one team's line at a meet or tournament, not a matchup:
    /// golf, cross country and track always; other sports (a wrestling
    /// tournament) when there is no opponent and the result is a placing.
    static func isMeetRow(_ row: FeedGame, sport: Sport) -> Bool {
        if sport.isMeetSport { return true }
        return (row.opponent?.id ?? 0) == 0 && row.result?.teamScore?.value == nil
            && row.result?.opponentScore?.value == nil && placing(row.resultText) != nil
    }

    private static func meetTitle(_ row: FeedGame, sport: Sport) -> String {
        for raw in [row.opponent?.title, row.tournament?.title] {
            if let t = raw?.trimmingCharacters(in: .whitespaces), !t.isEmpty { return t }
        }
        return sport.rawValue
    }

    /// One meet card from every conference school's row for it. Finished
    /// once any team has a placing; a past meet with no placings and no
    /// results link was canceled or never reported, so it is dropped.
    static func mapMeet(_ rows: [FeedGame], byPresto: [Int: School], now: Date, conference: Conference) -> Game? {
        guard let first = rows.first, let sport = sport(fromShortname: first.sport?.shortname),
              let dayText = first.date?.prefix(10) else { return nil }
        let title = meetTitle(first, sport: sport)
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = conference.timeZone
        let dayParts = dayText.split(separator: "-").compactMap { Int($0) }
        guard dayParts.count == 3,
              let dayStart = cal.date(from: DateComponents(year: dayParts[0], month: dayParts[1], day: dayParts[2]))
        else { return nil }

        let timed = rows.filter { $0.allDay != true && $0.date?.hasSuffix("T00:00:00") == false }
        let allDay = timed.isEmpty
        // All-day meets sit at local noon so the day reads right in any US time zone.
        let date: Date
        if allDay {
            date = dayStart.addingTimeInterval(12 * 3600)
        } else if let earliest = timed.compactMap({ Self.date(of: $0, in: conference.timeZone) }).min() {
            date = earliest
        } else {
            return nil
        }

        var bySchool: [String: MeetEntry] = [:]
        for row in rows {
            guard let presto = row.school?.id, let school = byPresto[presto] else { continue }
            let entry = MeetEntry(school: school, result: placing(row.resultText))
            if bySchool[school.id]?.result == nil { bySchool[school.id] = entry }
        }
        let entries = bySchool.values.sorted {
            let ra = placeRank($0.result), rb = placeRank($1.result)
            return ra != rb ? ra < rb : $0.school.name < $1.school.name
        }
        guard let lead = entries.first else { return nil }

        let results = rows.lazy.compactMap { cleanURL($0.media?.stats?.url, conference: conference)
            ?? cleanURL($0.result?.boxscore?.url, conference: conference) }.first
        let hasPlacing = entries.contains { $0.result != nil }
        let today = cal.startOfDay(for: now)
        let status: GameStatus
        if hasPlacing { status = .finished }
        else if dayStart >= today { status = .upcoming }
        else if results != nil { status = .finished }
        else { return nil }

        let slug = title.lowercased().replacingOccurrences(of: #"[^a-z0-9]+"#, with: "-", options: .regularExpression)
            .trimmingCharacters(in: CharacterSet(charactersIn: "-"))
        let host = School(id: "meet-" + slug, name: title, nickname: "", abbreviation: abbreviation(for: title),
                          colorHex: "3D4759", secondaryHex: "9EA2A2", youtubeChannel: nil)
        return Game(
            id: "meet-\(rows.map(\.id).min() ?? first.id)",
            sport: sport,
            home: GameTeamSide(school: lead.school, score: nil, record: nil, rank: nil),
            away: GameTeamSide(school: host, score: nil, record: nil, rank: nil),
            date: date,
            status: status,
            period: status == .finished ? "Final" : nil,
            venue: rows.lazy.compactMap { $0.location?.trimmingCharacters(in: .whitespaces) }.first { !$0.isEmpty },
            videoURL: rows.lazy.compactMap { cleanURL($0.media?.video?.url, conference: conference) }.first,
            hlsURL: nil,
            statsURL: results,
            isConference: rows.contains { $0.isConference == true },
            liveStatsURL: nil,
            postseason: postseasonName(of: first, sport: sport),
            isExhibition: false,
            meet: title,
            entries: entries,
            allDay: allDay
        )
    }

    /// How long after tipoff a game without a posted score counts as live.
    static func liveWindow(for sport: Sport) -> TimeInterval {
        switch sport {
        case .football: return 4 * 3600
        case .baseball, .softball: return 3.5 * 3600
        case .mensSoccer, .womensSoccer: return 2.25 * 3600
        default: return 2.75 * 3600
        }
    }

    private static let utcFormatter: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd'T'HH:mm:ss"
        f.timeZone = TimeZone(identifier: "UTC")
        return f
    }()

    static func date(of row: FeedGame, in zone: TimeZone = TimeZone(identifier: "America/Denver")!) -> Date? {
        if let utc = row.dateUTC, let d = utcFormatter.date(from: utc) { return d }
        guard let local = row.date else { return nil }
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd'T'HH:mm:ss"
        f.timeZone = zone
        return f.date(from: local)
    }

    /// Maps the raw feed into enriched schools + deduplicated games.
    static func mapCatalog(
        _ feed: [FeedGame],
        base: [School],
        now: Date = Date(),
        conference: Conference = Conferences.frontier
    ) -> (schools: [School], games: [Game]) {
        var byID = Dictionary(base.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        var idMap = conference.schoolIDs
        func dateOf(_ row: FeedGame) -> Date? { Self.date(of: row, in: conference.timeZone) }
        func siteURL(_ raw: String?) -> URL? { Self.cleanURL(raw, conference: conference) }

        // Schools missing from the id map are matched by name (e.g. a soccer
        // affiliate that only appears in season), or by another name the
        // conference site uses for them (Conference.schoolNames).
        for row in feed {
            guard let fs = row.school, let presto = fs.id, idMap[presto] == nil,
                  let title = fs.title?.trimmingCharacters(in: .whitespaces)
            else { continue }
            let known = base.first(where: { $0.name.compare(title, options: .caseInsensitive) == .orderedSame })
                ?? conference.schoolID(named: title).flatMap { id in base.first { $0.id == id } }
            if let known { idMap[presto] = known.id }
        }

        // Pass 1: enrich member schools with live colors, logos, records.
        for row in feed {
            guard let fs = row.school, let presto = fs.id else { continue }
            let appID = idMap[presto] ?? "\(conference.id)-\(presto)"
            var school = byID[appID] ?? School(
                id: appID,
                name: fs.title?.trimmingCharacters(in: .whitespaces) ?? "School \(presto)",
                nickname: fs.mascot ?? "",
                abbreviation: fs.abbreviation ?? Self.abbreviation(for: fs.title ?? "FC"),
                colorHex: "4FA3E3",
                secondaryHex: "FFFFFF",
                youtubeChannel: fs.youtubeUsername.map { "https://www.youtube.com/@\($0)/streams" }
            )
            // Some sites leave every school at black ("#000000"): not a color.
            if let hex = fs.primaryBackground?.trimmingCharacters(in: CharacterSet(charactersIn: "# ")),
               hex.count == 6, hex != "000000" {
                school.colorHex = hex
            }
            if let logo = fs.image?.url, !logo.isEmpty {
                school.logoPath = logo.hasPrefix("/") ? conference.baseURL.absoluteString + logo : logo
            }
            byID[appID] = school
        }

        var schools = base.map { byID[$0.id] ?? $0 }
        for (_, school) in byID where !schools.contains(where: { $0.id == school.id }) {
            schools.append(school)
        }
        schools.sort { $0.name < $1.name }
        let byPresto = Dictionary(uniqueKeysWithValues:
            idMap.compactMap { presto, appID in byID[appID].map { (presto, $0) } })

        // Pass 2: map rows to games, preferring the home school's copy of
        // conference matchups and dropping the mirror row.
        var seen = Set<String>()
        var games: [Game] = []
        let ordered = feed.sorted { a, b in
            (a.locationIndicator == "H" ? 0 : 1) < (b.locationIndicator == "H" ? 0 : 1)
        }

        /// Same sport + date + unordered school pair; nil for non-conference rows.
        func pairKey(_ row: FeedGame, _ sport: Sport, _ date: Date, _ presto: Int) -> String? {
            guard let oppPresto = row.opponent?.id, oppPresto != 0 else { return nil }
            return "\(sport.rawValue)|\(Int(date.timeIntervalSince1970))|\(min(presto, oppPresto))-\(max(presto, oppPresto))"
        }

        // Either school's copy may carry the SIDEARM live-stats link (the
        // other often links PrestoSports), so collect them before dedup.
        var sidearmLinks: [String: URL] = [:]
        for row in feed {
            guard let link = siteURL(row.media?.stats?.url), SidearmLiveStats.isSidearmLink(link),
                  let sport = sport(fromShortname: row.sport?.shortname),
                  let date = dateOf(row), let presto = row.school?.id,
                  let key = pairKey(row, sport, date, presto)
            else { continue }
            if sidearmLinks[key] == nil { sidearmLinks[key] = link }
        }

        var meetRows: [String: [FeedGame]] = [:]
        var meetOrder: [String] = []

        for row in ordered {
            guard let sport = sport(fromShortname: row.sport?.shortname),
                  let date = dateOf(row),
                  let fs = row.school, let presto = fs.id,
                  let schoolSide = byPresto[presto]
            else { continue }

            // Meets: every school's row for the same event becomes one card.
            if isMeetRow(row, sport: sport) {
                let day = row.date.map { String($0.prefix(10)) } ?? "\(Int(date.timeIntervalSince1970) / 86400)"
                let key = "\(sport.rawValue)|\(day)|\(meetTitle(row, sport: sport).lowercased())"
                if meetRows[key] == nil { meetOrder.append(key) }
                meetRows[key, default: []].append(row)
                continue
            }

            // Dedup conference pairs: same sport + date + unordered school pair.
            let key = pairKey(row, sport, date, presto)
            if let key {
                guard seen.insert(key).inserted else { continue }
            }

            let opponent: School
            if let oppPresto = row.opponent?.id, let member = byPresto[oppPresto] {
                opponent = member
            } else {
                let title = (row.opponent?.title ?? "Opponent").trimmingCharacters(in: .whitespaces)
                opponent = School(
                    id: "opp-" + title.lowercased().replacingOccurrences(of: " ", with: "-"),
                    name: title,
                    nickname: row.opponent?.mascot ?? "",
                    abbreviation: abbreviation(for: title),
                    colorHex: "3D4759",
                    secondaryHex: "9EA2A2",
                    youtubeChannel: nil
                )
            }

            let schoolScore = row.result?.teamScore?.value
            let oppScore = row.result?.opponentScore?.value

            let status: GameStatus
            if schoolScore != nil || oppScore != nil {
                status = .finished
            } else if date <= now, now <= date.addingTimeInterval(liveWindow(for: sport)) {
                status = .live
            } else if date > now {
                status = .upcoming
            } else {
                continue // long past with no result: canceled or never reported
            }

            let record = fs.record.flatMap { r -> String? in
                guard let w = r.wins?.value, let l = r.losses?.value else { return nil }
                if let t = r.ties?.value, t > 0 { return "\(w)-\(l)-\(t)" }
                return "\(w)-\(l)"
            }

            let schoolTeam = GameTeamSide(school: schoolSide, score: schoolScore, record: record, rank: nil)
            let oppTeam = GameTeamSide(school: opponent, score: oppScore, record: nil, rank: nil)
            let schoolIsHome = row.locationIndicator == "H"

            let videoURL = siteURL(row.media?.video?.url)
            let liveStats = siteURL(row.media?.stats?.url)
            let boxscore = siteURL(row.result?.boxscore?.url)
            let sidearm = key.flatMap { sidearmLinks[$0] }
                ?? liveStats.flatMap { SidearmLiveStats.isSidearmLink($0) ? $0 : nil }

            games.append(Game(
                id: "fc-\(row.id)",
                sport: sport,
                home: schoolIsHome ? schoolTeam : oppTeam,
                away: schoolIsHome ? oppTeam : schoolTeam,
                date: date,
                status: status,
                period: status == .live ? "In Progress" : (status == .finished ? "Final" : nil),
                venue: row.location,
                videoURL: videoURL,
                hlsURL: nil,
                statsURL: status == .finished ? (boxscore ?? liveStats) : liveStats,
                isConference: row.isConference ?? false,
                liveStatsURL: sidearm,
                postseason: postseasonName(of: row, sport: sport),
                isExhibition: row.type == "S"
            ))
        }

        for key in meetOrder {
            if let meet = mapMeet(meetRows[key] ?? [], byPresto: byPresto, now: now, conference: conference) {
                games.append(meet)
            }
        }

        games.sort { $0.date < $1.date }
        return (schools, games)
    }

    /// Event name for postseason games ("NAIA Football Championship Series"),
    /// nil for the regular season. Tournament rows count even if not typed "P".
    static func postseasonName(of row: FeedGame, sport: Sport? = nil) -> String? {
        let title = row.tournament?.title?.trimmingCharacters(in: .whitespacesAndNewlines)
        guard row.type == "P" || (title?.isEmpty == false) else { return nil }
        guard let title, !title.isEmpty else { return withSport("Postseason", sport) }
        // Drop a leading season ("2026 " / "2026-27 ").
        let cleaned = title.replacingOccurrences(of: #"^\d{4}(-\d{2,4})?\s+"#, with: "",
                                                 options: .regularExpression)
        return withSport(cleaned.isEmpty ? title : cleaned, sport)
    }

    private static let sportWords = ["football", "basketball", "volleyball", "soccer", "baseball",
                                     "softball", "golf", "track", "cross country", "wrestling"]

    /// "NAIA Championships" says nothing about the sport when several are on
    /// at once, so name it: "NAIA Volleyball Championships",
    /// "Men's Soccer · Postseason". Names that already say it stay as they are.
    static func withSport(_ name: String, _ sport: Sport?) -> String {
        guard let sport, !sportWords.contains(where: { name.lowercased().contains($0) }) else { return name }
        if name.hasPrefix("NAIA ") { return "NAIA \(sport.rawValue) " + name.dropFirst(5) }
        return "\(sport.rawValue) · \(name)"
    }

    static func abbreviation(for title: String) -> String {
        let words = title.split(separator: " ").filter { $0.first?.isLetter == true }
        if words.count >= 2 {
            return words.prefix(4).compactMap { $0.first.map(String.init) }.joined().uppercased()
        }
        return String(title.prefix(4)).uppercased()
    }

    static func cleanURL(_ raw: String?, conference: Conference = Conferences.frontier) -> URL? {
        guard var s = raw?.trimmingCharacters(in: .whitespacesAndNewlines), !s.isEmpty else { return nil }
        if s.hasPrefix("/") { s = conference.baseURL.absoluteString + s }
        guard let url = URL(string: s), let scheme = url.scheme, scheme.hasPrefix("http") else { return nil }
        return url
    }
}

// MARK: - Stream map (streams.json in the GitHub repo)
//
// Maps direct HLS URLs onto games so they play inside the app instead of
// handing off to YouTube. "games" entries (keyed by app game id, e.g.
// "fc-29813") override "schools" entries (keyed by school id, applied to
// that school's HOME games). Edit streams.json on GitHub; running apps
// pick it up on their next refresh — no app update needed.

struct StreamMap: Decodable {
    var schools: [String: String]?
    var games: [String: String]?

    func apply(to games: [Game]) -> [Game] {
        games.map { game in
            var g = game
            let raw = self.games?[game.id] ?? schools?[game.home.school.id]
            if let raw,
               let url = URL(string: raw),
               url.scheme?.hasPrefix("http") == true {
                g.hlsURL = url
            }
            return g
        }
    }
}

// MARK: - Standings (parsed from standings.aspx HTML tables)

enum StandingsParser {

    /// Parses a SIDEARM `sidearm-standings-table` page. The mobile
    /// (`hide-on-large`) cells are School, CONF, OVERALL in that order.
    /// `conference` matches the other names its site uses for schools.
    static func parse(html: String, sport: Sport, schools: [School], conference: Conference? = nil,
                      season fallbackSeason: String = "2026-27") -> StandingsTable? {
        let season = firstMatch(in: html, pattern: "<caption[^>]*>\\s*(\\S+)") ?? fallbackSeason

        guard let bodyStart = html.range(of: "<tbody>"),
              let bodyEnd = html.range(of: "</tbody>", range: bodyStart.upperBound..<html.endIndex)
        else { return nil }
        let body = String(html[bodyStart.upperBound..<bodyEnd.lowerBound])

        // Which mobile columns hold the records. Most sites show School, CONF,
        // OVERALL; some add win % (Sooner) or show points and no overall
        // record (SSAC soccer: School, CPts, Conf).
        let head = String(html[..<bodyStart.lowerBound])
        let thead = head.range(of: "<thead", options: .backwards).map { String(head[$0.lowerBound...]) } ?? ""
        let headers = matches(in: thead, pattern: "<th class=\"hide-on-large[^\"]*\"[^>]*>(.*?)</th>")
            .map { stripTags($0).lowercased() }
        let columns = recordColumns(headers)

        var rows: [StandingRow] = []
        for chunk in body.components(separatedBy: "<tr") where chunk.contains("schedule.aspx") {
            let cells = matches(in: chunk, pattern: "<td class=\"hide-on-large\"[^>]*>(.*?)</td>")
            guard cells.count > max(columns.conference, columns.overall ?? 0) else { continue }

            let schoolCell = cells[0]
            // The name is the schedule link's text; after it come marks: a
            // national rank, "(#6)" or "[#9]", and clinch letters. Frontier
            // marks champions with ✻ or *; other sites append x/y/z letters
            // ("xyz", "X Y", "-- xy"), y = regular-season title.
            let rankPattern = "[\\(\\[]#(\\d+)[\\)\\]]"
            let rank = firstMatch(in: schoolCell, pattern: rankPattern).flatMap(Int.init)
            let linked = firstMatch(in: schoolCell, pattern: "<a [^>]*>(.*?)</a>")
            var marks = linked == nil ? "" : stripTags(firstMatch(in: schoolCell, pattern: "</a>(.*)$") ?? "")
            var name = stripTags(linked ?? schoolCell)
            name = name.replacingOccurrences(of: "\\s*" + rankPattern, with: "", options: .regularExpression)
            if let r = name.range(of: "\\s+[xyzXYZ](\\s?[xyzXYZ]){0,2}$", options: .regularExpression) {
                marks += name[r]
                name.removeSubrange(r)
            }
            marks = marks.replacingOccurrences(of: rankPattern, with: "", options: .regularExpression)
            let clinched = name.contains("✻") || name.hasSuffix("*") || marks.contains("✻") || marks.contains("*")
                || marks.lowercased().contains("y")
            name = name.replacingOccurrences(of: "✻", with: "")
                .replacingOccurrences(of: "*", with: "")
                .trimmingCharacters(in: .whitespacesAndNewlines)
            guard !name.isEmpty else { continue }

            let school = schools.first {
                $0.name.compare(name, options: .caseInsensitive) == .orderedSame
            } ?? conference?.schoolID(named: name).flatMap { id in schools.first { $0.id == id } } ?? School(
                id: "st-" + name.lowercased().replacingOccurrences(of: " ", with: "-"),
                name: name,
                nickname: "",
                abbreviation: FeedMapper.abbreviation(for: name),
                colorHex: "3D4759",
                secondaryHex: "9EA2A2",
                youtubeChannel: nil
            )

            rows.append(StandingRow(
                school: school,
                division: "",
                conferenceRecord: stripTags(cells[columns.conference]),
                overallRecord: columns.overall.map { stripTags(cells[$0]) } ?? "—",
                rank: rank,
                clinched: clinched
            ))
        }

        guard !rows.isEmpty else { return nil }
        return StandingsTable(sport: sport, season: season, rows: rows)
    }

    /// The conference and overall record columns among the mobile headers
    /// (lowercased); School, CONF, OVERALL when a page has no headers.
    static func recordColumns(_ headers: [String]) -> (conference: Int, overall: Int?) {
        guard !headers.isEmpty else { return (1, 2) }
        let usable = headers.indices.dropFirst().filter {
            !headers[$0].contains("%") && !headers[$0].contains("pts") && !headers[$0].hasPrefix("pct")
        }
        let overall = usable.first { headers[$0].hasPrefix("overall") || headers[$0] == "ovr" || headers[$0] == "ovl" }
        return (usable.first { $0 != overall } ?? 1, overall)
    }

    // MARK: tiny regex helpers

    private static func firstMatch(in text: String, pattern: String) -> String? {
        guard let re = try? NSRegularExpression(pattern: pattern, options: [.dotMatchesLineSeparators]),
              let m = re.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)),
              m.numberOfRanges > 1,
              let r = Range(m.range(at: 1), in: text)
        else { return nil }
        return String(text[r])
    }

    private static func matches(in text: String, pattern: String) -> [String] {
        guard let re = try? NSRegularExpression(pattern: pattern, options: [.dotMatchesLineSeparators]) else { return [] }
        return re.matches(in: text, range: NSRange(text.startIndex..., in: text)).compactMap { m in
            guard m.numberOfRanges > 1, let r = Range(m.range(at: 1), in: text) else { return nil }
            return String(text[r])
        }
    }

    private static func stripTags(_ html: String) -> String {
        html.replacingOccurrences(of: "<[^>]+>", with: " ", options: .regularExpression)
            .replacingOccurrences(of: "&amp;", with: "&")
            .replacingOccurrences(of: "&#39;", with: "'")
            .replacingOccurrences(of: "\\s+", with: " ", options: .regularExpression)
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
