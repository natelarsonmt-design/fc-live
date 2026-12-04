import Foundation

/// Most schools list their YouTube channel, not the game's video, as the
/// stream link. To play a game the moment Watch is tapped, this reads the
/// channel's Live tab (the public page, as a browser would) and picks the
/// broadcast whose title names the game's teams and sport and whose date
/// fits the game. Kotlin twin: data/YouTubeLookup.kt.
enum YouTubeLookup {
    struct Broadcast: Equatable {
        var id: String
        var title: String
        var live = false
        /// Exact start of a scheduled stream, when the page gives it.
        var startTime: Date?
        /// "Scheduled for 12/5/26, 6:30 PM": the day only (year, month, day).
        var scheduledDay: DateComponents?
        /// "Streamed 13 hours ago", "5d ago".
        var age: String?
    }

    /// The channel's root for @handle, /channel/, /c/ and /user/ links;
    /// nil for single videos and other sites.
    static func channelURL(_ url: URL?) -> URL? {
        guard let url, let host = url.host?.lowercased(),
              host == "youtube.com" || host.hasSuffix(".youtube.com") else { return nil }
        let parts = url.pathComponents.filter { $0 != "/" }
        guard let first = parts.first else { return nil }
        if first.hasPrefix("@") { return URL(string: "https://www.youtube.com/\(first)") }
        if ["channel", "c", "user"].contains(first), parts.count >= 2 {
            return URL(string: "https://www.youtube.com/\(first)/\(parts[1])")
        }
        return nil
    }

    // MARK: fetch

    private static var cache: [URL: (at: Date, list: [Broadcast])] = [:]
    private static let lock = NSLock()

    /// The video id of the game's broadcast on its channel link, or nil.
    static func find(for game: Game, now: Date = Date()) async -> String? {
        guard let channel = channelURL(game.videoURL) else { return nil }
        lock.lock()
        let cached = cache[channel].flatMap { now.timeIntervalSince($0.at) < 180 ? $0.list : nil }
        lock.unlock()
        var list = cached
        if list == nil {
            var request = URLRequest(url: channel.appendingPathComponent("streams"))
            request.timeoutInterval = 10
            request.setValue(FCSportsAPI.boxScoreUserAgent, forHTTPHeaderField: "User-Agent")
            request.setValue("en-US,en;q=0.8", forHTTPHeaderField: "Accept-Language")
            guard let (data, response) = try? await URLSession.shared.data(for: request),
                  (response as? HTTPURLResponse)?.statusCode == 200 else { return nil }
            let found = broadcasts(html: String(decoding: data, as: UTF8.self))
            lock.lock()
            cache[channel] = (now, found)
            lock.unlock()
            list = found
        }
        return pick(for: game, from: list ?? [], now: now)?.id
    }

    // MARK: doubleheaders

    private static var starts: [String: Date?] = [:]

    /// Seconds into a finished stream where the game begins, when the stream
    /// also carried an earlier game (a doubleheader's women's game, then the
    /// men's); nil to play from the top.
    static func startOffset(videoID: String, for game: Game) async -> Int? {
        guard game.status == .finished else { return nil }
        lock.lock()
        let cached = starts[videoID]
        lock.unlock()
        var start: Date?
        if let cached {
            start = cached
        } else {
            guard let url = URL(string: "https://www.youtube.com/watch?v=\(videoID)") else { return nil }
            var request = URLRequest(url: url)
            request.timeoutInterval = 8
            request.setValue(FCSportsAPI.boxScoreUserAgent, forHTTPHeaderField: "User-Agent")
            request.setValue("en-US,en;q=0.8", forHTTPHeaderField: "Accept-Language")
            guard let (data, response) = try? await URLSession.shared.data(for: request),
                  (response as? HTTPURLResponse)?.statusCode == 200 else { return nil }
            start = streamStart(html: String(decoding: data, as: UTF8.self))
            lock.lock()
            starts[videoID] = .some(start)
            lock.unlock()
        }
        guard let start else { return nil }
        return offset(streamStart: start, gameStart: game.date)
    }

    /// When a finished live stream went on the air ("startTimestamp" on its
    /// watch page); nil for uploads and streams still live.
    static func streamStart(html: String) -> Date? {
        guard html.contains("\"endTimestamp\":\""),
              let range = html.range(of: "\"startTimestamp\":\"") else { return nil }
        let rest = html[range.upperBound...]
        guard let end = rest.firstIndex(of: "\"") else { return nil }
        return ISO8601DateFormatter().date(from: String(rest[..<end]))
    }

    /// A stream that began 45+ minutes before the game's tip carried another
    /// game first: start a minute before the scheduled tip.
    static func offset(streamStart: Date, gameStart: Date) -> Int? {
        let seconds = Int(gameStart.timeIntervalSince(streamStart))
        return seconds >= 45 * 60 ? seconds - 60 : nil
    }

    // MARK: page

    /// The broadcasts listed on a channel page, newest first.
    static func broadcasts(html: String) -> [Broadcast] {
        guard let data = initialData(html) else { return [] }
        var out: [Broadcast] = []
        var seen = Set<String>()
        func add(_ b: Broadcast?) {
            if let b, seen.insert(b.id).inserted { out.append(b) }
        }
        func walk(_ e: Any) {
            if let o = e as? [String: Any] {
                for key in ["videoWithContextRenderer", "videoRenderer", "gridVideoRenderer"] {
                    if let v = o[key] as? [String: Any] { add(classic(v)); return }
                }
                if let v = o["lockupViewModel"] as? [String: Any] { add(lockup(v)); return }
                for value in o.values { walk(value) }
            } else if let a = e as? [Any] {
                for value in a { walk(value) }
            }
        }
        walk(data)
        return out
    }

    /// ytInitialData: a JSON object on desktop pages, a JS string of it on
    /// mobile ones.
    static func initialData(_ html: String) -> Any? {
        guard let marker = html.range(of: "ytInitialData = ") else { return nil }
        let rest = html[marker.upperBound...]
        var json: String
        if rest.first == "'" {
            var out = ""
            var chars = rest.dropFirst().makeIterator()
            func hex(_ n: Int) -> Character? {
                var s = ""
                for _ in 0..<n { guard let c = chars.next() else { return nil }; s.append(c) }
                guard let code = UInt32(s, radix: 16), let scalar = Unicode.Scalar(code) else { return nil }
                return Character(scalar)
            }
            while let c = chars.next() {
                if c == "'" { break }
                if c == "\\" {
                    guard let n = chars.next() else { break }
                    switch n {
                    case "x": if let h = hex(2) { out.append(h) }
                    case "u": if let h = hex(4) { out.append(h) }
                    case "n": out.append("\n")
                    default: out.append(n)
                    }
                    continue
                }
                out.append(c)
            }
            json = out
        } else {
            guard let end = rest.range(of: ";</script>") else { return nil }
            json = String(rest[..<end.lowerBound])
        }
        return try? JSONSerialization.jsonObject(with: Data(json.utf8))
    }

    private static func text(_ e: Any?) -> String? {
        guard let o = e as? [String: Any] else { return nil }
        if let s = o["simpleText"] as? String { return s }
        if let runs = o["runs"] as? [[String: Any]] {
            let s = runs.compactMap { $0["text"] as? String }.joined()
            if !s.isEmpty { return s }
        }
        return o["content"] as? String
    }

    private static func raw(_ e: Any?) -> String {
        guard let e, JSONSerialization.isValidJSONObject(e),
              let data = try? JSONSerialization.data(withJSONObject: e) else { return "" }
        return String(decoding: data, as: UTF8.self)
    }

    /// videoWithContextRenderer (mobile) / videoRenderer (desktop, older).
    private static func classic(_ v: [String: Any]) -> Broadcast? {
        guard let id = v["videoId"] as? String,
              let title = text(v["headline"]) ?? text(v["title"]) else { return nil }
        let s = raw(v)
        let start = ((v["upcomingEventData"] as? [String: Any])?["startTime"] as? String)
            .flatMap(TimeInterval.init).map { Date(timeIntervalSince1970: $0) }
        return Broadcast(id: id, title: title,
                         live: s.contains("\"style\":\"LIVE\"") || s.contains("BADGE_STYLE_TYPE_LIVE_NOW"),
                         startTime: start, age: text(v["publishedTimeText"]))
    }

    /// lockupViewModel (desktop, current).
    private static func lockup(_ v: [String: Any]) -> Broadcast? {
        guard let id = v["contentId"] as? String,
              (v["contentType"] as? String)?.contains("VIDEO") == true,
              let md = (v["metadata"] as? [String: Any])?["lockupMetadataViewModel"] as? [String: Any],
              let title = (md["title"] as? [String: Any])?["content"] as? String else { return nil }
        var parts: [String] = []
        func texts(_ e: Any?) {
            if let o = e as? [String: Any] {
                if let t = (o["text"] as? [String: Any])?["content"] as? String { parts.append(t) }
                for value in o.values { texts(value) }
            } else if let a = e as? [Any] {
                for value in a { texts(value) }
            }
        }
        texts(md["metadata"])
        let image = raw(v["contentImage"])
        let scheduled = parts.first { $0.hasPrefix("Scheduled for") || $0.hasPrefix("Premieres") }
        return Broadcast(id: id, title: title,
                         live: image.contains("BADGE_STYLE_LIVE") || image.contains("\"text\":\"LIVE\""),
                         scheduledDay: scheduled.flatMap(scheduledDay),
                         age: parts.first { $0.hasSuffix("ago") })
    }

    static func scheduledDay(_ text: String) -> DateComponents? {
        guard let m = text.range(of: #"(\d{1,2})/(\d{1,2})/(\d{2,4})"#, options: .regularExpression) else { return nil }
        let nums = text[m].split(separator: "/").compactMap { Int($0) }
        guard nums.count == 3 else { return nil }
        return DateComponents(year: nums[2] < 100 ? 2000 + nums[2] : nums[2], month: nums[0], day: nums[1])
    }

    // MARK: matching

    /// When a broadcast went out, give or take: (estimate, tolerance).
    static func streamedAt(_ age: String, now: Date) -> (Date, TimeInterval)? {
        let lower = age.lowercased()
        let pattern = #"(\d+)\s*(seconds?|minutes?|mins?|hours?|hrs?|days?|weeks?|months?|years?|mo|[smhdwy])\s+ago"#
        guard let regex = try? NSRegularExpression(pattern: pattern),
              let m = regex.firstMatch(in: lower, range: NSRange(lower.startIndex..., in: lower)),
              let nRange = Range(m.range(at: 1), in: lower), let uRange = Range(m.range(at: 2), in: lower),
              let n = Double(lower[nRange]) else { return nil }
        let unit = String(lower[uRange])
        let hour: TimeInterval = 3600, day: TimeInterval = 86400
        if unit.hasPrefix("s") || unit == "m" || unit.hasPrefix("min") { return (now - n * 60, 10 * hour) }
        if unit.hasPrefix("h") { return (now - n * hour, 10 * hour) }
        if unit.hasPrefix("d") { return (now - n * day, 36 * hour) }
        if unit.hasPrefix("w") { return (now - (n * 7 + 3) * day, 4 * day) }
        if unit.hasPrefix("mo") { return (now - (n * 30 + 15) * day, 17 * day) }
        return nil   // a year or more: not this season's game
    }

    private static let sportWords: [(String, [String])] = [
        ("basketball", ["basketball", "bball", "hoops", "mbb", "wbb", "mbkb", "wbkb"]),
        ("volleyball", ["volleyball", "vball"]),
        ("football", ["football"]),
        ("soccer", ["soccer", "msoc", "wsoc"]),
        ("baseball", ["baseball"]),
        ("softball", ["softball"]),
        ("wrestling", ["wrestling"]),
        ("hockey", ["hockey"]),
        ("golf", ["golf"]),
        ("track", ["track"]),
        ("cross country", ["cross country", "xc"]),
    ]
    private static let womenWords = ["women", "womens", "woman", "lady", "ladies", "girls", "wbb", "wbkb", "wsoc"]
    private static let menWords = ["men", "mens", "boys", "mbb", "mbkb", "msoc"]
    private static let commonWords: Set<String> = [
        "university", "college", "state", "of", "the", "and", "at", "vs", "school", "institute",
        "montana", "oregon", "idaho", "dakota", "washington", "nebraska", "iowa", "kansas", "california", "arizona",
        "north", "south", "east", "west", "northern", "southern", "eastern", "western", "central", "tech",
        "christian", "saint", "st", "mount", "mt", "valley", "city", "new", "lake", "river", "county", "community",
    ]

    static func norm(_ s: String) -> String {
        let cleaned = s.lowercased().replacingOccurrences(of: "’", with: "'").replacingOccurrences(of: "'", with: "")
            .replacingOccurrences(of: "[^a-z0-9]+", with: " ", options: .regularExpression)
            .trimmingCharacters(in: .whitespaces)
        return " \(cleaned) "
    }

    private static func has(_ title: String, _ phrase: String) -> Bool {
        !phrase.trimmingCharacters(in: .whitespaces).isEmpty && title.contains(norm(phrase))
    }

    /// How plainly the title names a school: its name, abbreviation or
    /// nickname, else one of its less common words.
    private static func teamScore(_ title: String, _ school: School) -> Int {
        if has(title, school.name) { return 4 }
        if school.abbreviation.count >= 3, has(title, school.abbreviation) { return 4 }
        if school.nickname.count >= 4, has(title, school.nickname) { return 3 }
        let words = norm(school.name).split(separator: " ").map(String.init)
        if words.contains(where: { $0.count >= 4 && !commonWords.contains($0) && has(title, $0) }) { return 2 }
        return 0
    }

    private static func sportOf(_ sport: Sport) -> String? {
        let t = sport.rawValue.lowercased()
        return sportWords.first { t.contains($0.0) }?.0
    }

    private static func genderOf(_ sport: Sport) -> Character? {
        if sport.rawValue.hasPrefix("Women's") { return "F" }
        if sport.rawValue.hasPrefix("Men's") { return "M" }
        switch sport {
        case .volleyball, .beachVolleyball, .softball: return "F"
        case .football, .baseball, .wrestling: return "M"
        default: return nil
        }
    }

    /// The game's broadcast among a channel's, or nil when none fits.
    static func pick(for game: Game, from list: [Broadcast], now: Date,
                     calendar: Calendar = .current) -> Broadcast? {
        let gameDay = calendar.startOfDay(for: game.date)
        let sport = sportOf(game.sport)
        let gender = genderOf(game.sport)
        let onNow = game.status == .live ||
            (abs(now.timeIntervalSince(game.date)) < 4 * 3600 && game.status != .finished)
        var best: Broadcast?
        var bestScore = Int.min
        for b in list {
            let title = norm(b.title)
            // Both teams named: the channel's own school is in every title.
            let home = teamScore(title, game.home.school)
            let away = teamScore(title, game.away.school)
            if min(home, away) < 2 { continue }
            let teams = home + away
            // Another sport named: not this game.
            let named = sportWords.filter { entry in entry.1.contains { word in has(title, word) } }.map { $0.0 }
            if !named.isEmpty, let sport, !named.contains(sport) { continue }
            let time: Int
            if b.live {
                time = onNow ? 4 : -1
            } else if let start = b.startTime {
                time = abs(start.timeIntervalSince(game.date)) <= 6 * 3600 ? 3 : -1
            } else if let comps = b.scheduledDay, let day = calendar.date(from: comps) {
                let days = calendar.dateComponents([.day], from: calendar.startOfDay(for: day), to: gameDay).day ?? 99
                time = abs(days) <= 1 ? 3 : -1
            } else if let age = b.age, let streamed = streamedAt(age, now: now) {
                time = abs(streamed.0.timeIntervalSince(game.date)) <= streamed.1 ? 3 : -1
            } else {
                time = -1
            }
            if time < 0 { continue }
            let women = womenWords.contains { has(title, $0) }
            let men = !women && menWords.contains { has(title, $0) }
            let g: Int
            if gender == nil || (!women && !men) { g = 0 }
            else if (gender == "F") == women { g = 2 }
            else { g = -2 }   // a doubleheader often runs as one stream
            let score = teams + time + g + (sport.map { named.contains($0) } == true ? 2 : 0)
            if score > bestScore { best = b; bestScore = score }
        }
        if let best { return best }
        // A live game whose stream title names no team: the channel's only live stream.
        if onNow {
            let live = list.filter(\.live)
            if live.count == 1 { return live[0] }
        }
        return nil
    }
}
