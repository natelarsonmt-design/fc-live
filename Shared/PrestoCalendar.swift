import Foundation

// MARK: - PrestoSports calendars
//
// PrestoSports conference sites publish one iCalendar feed per sport, linked
// from each schedule page:
//   GET https://<host>/sports/<code>/<season>/schedule?print=ical
// Every VEVENT is one game: SUMMARY "(Men's Basketball) Away at Home (61-88)"
// ("vs." at a neutral site), the score in the same order as the teams, and a
// DESCRIPTION that adds the venue or tournament and the result ("Final - OT").
// This turns those events into the FeedGame rows the SIDEARM calendar gives,
// so FeedMapper reads both platforms. Same as Android's PrestoCalendar.

enum PrestoCalendar {

    /// The feed's sport code ("mbkb"); nil for sports PrestoSports lists as
    /// meets (golf, cross country, track), which name no opponent.
    static func code(for sport: Sport) -> String? {
        switch sport {
        case .football: return "fball"
        case .mensBasketball: return "mbkb"
        case .womensBasketball: return "wbkb"
        case .volleyball: return "wvball"
        case .mensSoccer: return "msoc"
        case .womensSoccer: return "wsoc"
        case .baseball: return "bsb"
        case .softball: return "sball"
        default: return nil
        }
    }

    /// "2026-27": the season a date falls in. A new one starts in July.
    static func season(on date: Date, in zone: TimeZone) -> String {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = zone
        let parts = cal.dateComponents([.year, .month], from: date)
        let start = (parts.month ?? 1) >= 7 ? (parts.year ?? 2026) : (parts.year ?? 2026) - 1
        return "\(start)-" + String(format: "%02d", (start + 1) % 100)
    }

    /// One sport's feed on the conference site.
    static func url(for sport: Sport, conference: Conference, now: Date = Date()) -> URL? {
        guard let code = code(for: sport) else { return nil }
        let season = season(on: now, in: conference.timeZone)
        return URL(string: "https://\(conference.host)/sports/\(code)/\(season)/schedule?print=ical")
    }

    // MARK: Reading the feed

    /// Each VEVENT's properties, unfolded and unescaped. A date-only start
    /// is stored under "DTSTART;DATE".
    static func events(in ics: String) -> [[String: String]] {
        let unfolded = ics.replacingOccurrences(of: "\r\n", with: "\n")
            .replacingOccurrences(of: "\r", with: "\n")
            .replacingOccurrences(of: "\n ", with: "")
            .replacingOccurrences(of: "\n\t", with: "")
        var events: [[String: String]] = []
        var current: [String: String]?
        for line in unfolded.split(separator: "\n", omittingEmptySubsequences: true) {
            if line == "BEGIN:VEVENT" { current = [:]; continue }
            if line == "END:VEVENT" {
                if let c = current { events.append(c) }
                current = nil
                continue
            }
            guard current != nil, let colon = line.firstIndex(of: ":") else { continue }
            let head = line[..<colon]
            let params = head.split(separator: ";")
            guard var key = params.first.map({ String($0).uppercased() }) else { continue }
            if key == "DTSTART", params.dropFirst().contains(where: { $0.uppercased() == "VALUE=DATE" }) {
                key = "DTSTART;DATE"
            }
            if current?[key] == nil { current?[key] = unescape(String(line[line.index(after: colon)...])) }
        }
        return events
    }

    /// iCalendar text escapes, then the HTML entities PrestoSports leaves in.
    static func unescape(_ value: String) -> String {
        var out = ""
        var escaped = false
        for ch in value {
            if escaped {
                switch ch {
                case "n", "N": out.append(" ")
                default: out.append(ch)
                }
                escaped = false
            } else if ch == "\\" {
                escaped = true
            } else {
                out.append(ch)
            }
        }
        for (entity, text) in [("&amp;", "&"), ("&rsquo;", "'"), ("&lsquo;", "'"), ("&#39;", "'"), ("&apos;", "'"),
                               ("&quot;", "\""), ("&ldquo;", "\""), ("&rdquo;", "\""), ("&ndash;", "–"), ("&mdash;", "—")] {
            out = out.replacingOccurrences(of: entity, with: text)
        }
        return out
    }

    // MARK: Events → feed rows

    /// The calendar rows for every game a member school plays, in the same
    /// window as the SIDEARM calendar (two weeks back, four weeks out).
    /// `schools` are the conference's own (SampleData.set(for:).schools).
    static func feedGames(from ics: String, conference: Conference, schools: [School], now: Date = Date()) -> [FeedGame] {
        let members = Dictionary(conference.schoolIDs.map { ($0.value, $0.key) }, uniquingKeysWith: { Swift.min($0, $1) })
        let names = schools.filter { members[$0.id] != nil }

        func resolve(_ raw: String) -> String? {
            let name = clean(raw)
            let id = conference.schoolID(named: raw) ?? conference.schoolID(named: name)
                ?? names.first { $0.name.compare(name, options: .caseInsensitive) == .orderedSame }?.id
            return id.flatMap { members[$0] == nil ? nil : $0 }
        }

        let from = now.addingTimeInterval(-14 * 86400)
        let to = now.addingTimeInterval(29 * 86400)
        var rows: [FeedGame] = []
        var seen = Set<Int>()

        for event in events(in: ics) {
            if event["STATUS"]?.uppercased() == "CANCELLED" { continue }
            guard let sport = Self.sport(named: event["CATEGORIES"]), Self.code(for: sport) != nil,
                  var summary = event["SUMMARY"], let when = Self.start(of: event, zone: conference.timeZone),
                  when.date >= from, when.date <= to
            else { continue }

            // "(Men's Basketball) Away at Home (61-88)"
            if summary.hasPrefix("("), let close = summary.firstIndex(of: ")") {
                summary = String(summary[summary.index(after: close)...]).trimmingCharacters(in: .whitespaces)
            }
            var scores: (Int, Int)?
            if let r = summary.range(of: #"\s*\(\d+-\d+\)$"#, options: .regularExpression) {
                let digits = summary[r].split(whereSeparator: { !$0.isNumber }).compactMap { Int($0) }
                if digits.count == 2 { scores = (digits[0], digits[1]) }
                summary.removeSubrange(r)
            }
            guard let teams = Self.split(summary, resolve: resolve) else { continue }
            let leftID = resolve(teams.left), rightID = resolve(teams.right)
            guard leftID != nil || rightID != nil, clean(teams.left) != clean(teams.right) else { continue }

            // The rest of the description: venue, tournament, result.
            // It starts by repeating the category and summary:
            // "Men's Basketball: (Men's Basketball) A at B (61-88), …".
            var rest = event["DESCRIPTION"] ?? ""
            if let full = event["SUMMARY"], !full.isEmpty, let r = rest.range(of: full) {
                rest = String(rest[r.upperBound...])
            }
            rest = rest.replacingOccurrences(of: #"^\s*,\s*"#, with: "", options: .regularExpression)
            if let r = rest.range(of: #",?\s*Final[^,]*,\s*\d+-\d+\s*$"#, options: .regularExpression) {
                rest.removeSubrange(r)
            }
            if scores == nil,
               rest.range(of: #"(^|,\s*)(Postponed|Cancell?ed|Canceled)\s*$"#, options: [.regularExpression, .caseInsensitive]) != nil {
                continue // postponed to a date the feed doesn't give yet
            }
            rest = rest.trimmingCharacters(in: CharacterSet(charactersIn: " ,"))

            let pieces = rest.components(separatedBy: " | ").map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
            let exhibition = (rest + " " + summary).range(of: "exhibition|scrimmage", options: [.regularExpression, .caseInsensitive]) != nil
            let tournament = exhibition ? nil : pieces.first { isPostseason($0) }
            let venue = event["LOCATION"].flatMap { $0.isEmpty ? nil : $0 }
                ?? pieces.filter { $0 != tournament }.joined(separator: " | ").nilIfEmpty

            // One row from a member school's side: the home team when it is
            // a member, else the visitor.
            let schoolIsRight = rightID != nil
            let schoolName = schoolIsRight ? teams.right : teams.left
            let oppName = schoolIsRight ? teams.left : teams.right
            let schoolID = schoolIsRight ? rightID! : leftID!
            let oppID = schoolIsRight ? leftID : rightID
            let indicator = teams.neutral ? "N" : (schoolIsRight ? "H" : "A")
            let teamScore = scores.map { schoolIsRight ? $0.1 : $0.0 }
            let oppScore = scores.map { schoolIsRight ? $0.0 : $0.1 }

            let link = event["URL"].flatMap { $0.isEmpty ? nil : $0 }
            let liveLink = link.map { $0.contains("prestolivestats") } ?? false
            let id = stableID(event["UID"] ?? (summary + when.local))
            guard seen.insert(id).inserted else { continue }

            rows.append(FeedGame(
                id: id,
                date: when.local,
                dateUTC: when.utc,
                time: nil,
                location: venue,
                locationIndicator: indicator,
                isConference: oppID != nil && tournament == nil && !exhibition,
                sport: FeedSport(shortname: sport.calendarPath, title: sport.rawValue),
                school: FeedSchool(id: members[schoolID], title: clean(schoolName), abbreviation: nil, mascot: nil,
                                   primaryBackground: nil, youtubeUsername: nil, image: nil, record: nil, memberType: nil),
                opponent: FeedSchool(id: oppID.flatMap { members[$0] }, title: clean(oppName), abbreviation: nil, mascot: nil,
                                     primaryBackground: nil, youtubeUsername: nil, image: nil, record: nil, memberType: nil),
                result: FeedResult(status: scores == nil ? nil : "Final", teamScore: FlexInt(teamScore),
                                   opponentScore: FlexInt(oppScore),
                                   boxscore: scores != nil && !liveLink ? link.map { FeedLink(title: "Box Score", url: $0) } : nil),
                media: FeedMedia(tv: nil, video: nil,
                                 stats: liveLink || scores == nil ? link.map { FeedLink(title: "Live Stats", url: $0) } : nil),
                oppGameID: nil,
                type: exhibition ? "S" : (tournament == nil ? "R" : "P"),
                tournament: tournament.map { FeedTournament(title: $0, isChampionship: nil) },
                resultText: nil,
                allDay: when.utc == nil
            ))
        }
        return rows
    }

    // MARK: Helpers

    /// "Women's Volleyball" → .volleyball; the feed's category is the sport.
    static func sport(named category: String?) -> Sport? {
        guard let name = category?.split(separator: ",").first?.trimmingCharacters(in: .whitespaces) else { return nil }
        if name.caseInsensitiveCompare("Women's Volleyball") == .orderedSame { return .volleyball }
        return Sport.allCases.first { $0.rawValue.caseInsensitiveCompare(name) == .orderedSame }
    }

    /// A team name without its national rank ("#14 Bellevue (NE)") or doubled spaces.
    static func clean(_ name: String) -> String {
        name.replacingOccurrences(of: #"^#\d+\s+"#, with: "", options: .regularExpression)
            .replacingOccurrences(of: #"\s+"#, with: " ", options: .regularExpression)
            .trimmingCharacters(in: .whitespaces)
    }

    /// Splits "A at B" / "A vs. B". A name can itself contain " at "
    /// ("Southern University at New Orleans (LA) at Xavier (LA)"), so every
    /// split is tried and the one naming the most member schools wins.
    static func split(_ summary: String, resolve: (String) -> String?) -> (left: String, right: String, neutral: Bool)? {
        var best: (left: String, right: String, neutral: Bool, score: Int)?
        for separator in [" at ", " vs. ", " vs "] {
            var search = summary.startIndex..<summary.endIndex
            while let r = summary.range(of: separator, range: search) {
                let left = summary[..<r.lowerBound].trimmingCharacters(in: .whitespaces)
                let right = summary[r.upperBound...].trimmingCharacters(in: .whitespaces)
                if !left.isEmpty, !right.isEmpty {
                    let score = (resolve(left) == nil ? 0 : 1) + (resolve(right) == nil ? 0 : 1)
                    if score > (best?.score ?? -1) { best = (left, right, separator != " at ", score) }
                }
                search = r.upperBound..<summary.endIndex
            }
        }
        return best.map { (left: $0.left, right: $0.right, neutral: $0.neutral) }
    }

    static func isPostseason(_ text: String) -> Bool {
        text.range(of: "championship|tournament|playoff|semifinal|quarterfinal|first round|second round|opening round|final four",
                   options: [.regularExpression, .caseInsensitive]) != nil
    }

    /// The start as the SIDEARM feed writes it: local "yyyy-MM-dd'T'HH:mm:ss"
    /// in the conference's zone, and UTC unless the game has a date only.
    static func start(of event: [String: String], zone: TimeZone) -> (date: Date, local: String, utc: String?)? {
        let out = DateFormatter()
        out.locale = Locale(identifier: "en_US_POSIX")
        out.dateFormat = "yyyy-MM-dd'T'HH:mm:ss"
        out.timeZone = zone
        let parse = DateFormatter()
        parse.locale = Locale(identifier: "en_US_POSIX")

        if let day = event["DTSTART;DATE"] {
            parse.dateFormat = "yyyyMMdd"
            parse.timeZone = zone
            guard let d = parse.date(from: String(day.prefix(8))) else { return nil }
            return (d, out.string(from: d), nil)
        }
        guard let raw = event["DTSTART"] else { return nil }
        if raw.hasSuffix("Z") {
            parse.dateFormat = "yyyyMMdd'T'HHmmss'Z'"
            parse.timeZone = TimeZone(identifier: "UTC")
            guard let d = parse.date(from: raw) else { return nil }
            out.timeZone = TimeZone(identifier: "UTC")
            let utc = out.string(from: d)
            out.timeZone = zone
            return (d, out.string(from: d), utc)
        }
        parse.dateFormat = "yyyyMMdd'T'HHmmss"
        parse.timeZone = zone
        guard let d = parse.date(from: raw) else { return nil }
        out.timeZone = TimeZone(identifier: "UTC")
        let utc = out.string(from: d)
        out.timeZone = zone
        return (d, out.string(from: d), utc)
    }

    /// A game id from the event's UID that is the same on every device and
    /// on Android (32-bit FNV-1a, made positive).
    static func stableID(_ text: String) -> Int {
        var hash: UInt32 = 2_166_136_261
        for byte in text.utf8 {
            hash ^= UInt32(byte)
            hash = hash &* 16_777_619
        }
        return Int(hash & 0x7FFF_FFFF)
    }

    // MARK: Direct reads

    /// When the relay can't answer, a phone reads the feeds itself: one
    /// sport after another, and each conference at most every 10 minutes
    /// (the feeds ask to be refreshed hourly).
    static let cache = TextCache(maxAge: 600)
}

/// A few recent texts by key, safe to use from any task.
final class TextCache: @unchecked Sendable {
    private let lock = NSLock()
    private var stored: [String: (at: Date, text: String)] = [:]
    let maxAge: TimeInterval

    init(maxAge: TimeInterval) { self.maxAge = maxAge }

    func text(for key: String, now: Date = Date()) -> String? {
        lock.lock(); defer { lock.unlock() }
        guard let hit = stored[key], now.timeIntervalSince(hit.at) < maxAge else { return nil }
        return hit.text
    }

    func store(_ text: String, for key: String, now: Date = Date()) {
        lock.lock(); defer { lock.unlock() }
        stored[key] = (now, text)
    }
}

private extension String {
    var nilIfEmpty: String? { isEmpty ? nil : self }
}
