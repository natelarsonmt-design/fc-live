import Foundation
import Combine

/// App-wide data model for the selected conference. Loads that conference's
/// bundled sample data instantly, then refreshes from its website.
@MainActor
final class AppModel: ObservableObject {
    @Published private(set) var conference: Conference
    @Published var games: [Game]
    @Published var news: [NewsItem]
    @Published var standings: [StandingsTable]
    @Published var lastRefreshed: Date?
    @Published var usingLiveData = false

    @Published var schools: [School]

    private static let lastConferenceKey = "homestand.lastConference"

    init(conference: Conference? = nil) {
        let c = conference
            ?? Edition.conference(UserDefaults.standard.string(forKey: Self.lastConferenceKey))
        let set = SampleData.set(for: c)
        let samples = Edition.sampleGames
        self.conference = c
        games = samples ? set.games : []
        news = samples ? set.news : []
        standings = samples ? set.standings : []
        // Member schools (names, colors) are real, and the feed mapper
        // builds on them, so they load either way.
        schools = set.schools
    }

    /// Switch conferences, then that conference's live feeds (callers start
    /// a refresh). Sample games show meanwhile only if the edition allows.
    func select(_ c: Conference) {
        UserDefaults.standard.set(c.id, forKey: Self.lastConferenceKey)
        guard c.id != conference.id else { return }
        let set = SampleData.set(for: c)
        let samples = Edition.sampleGames
        conference = c
        games = samples ? set.games : []
        news = samples ? set.news : []
        standings = samples ? set.standings : []
        schools = set.schools
        usingLiveData = false
        lastRefreshed = nil
    }

    /// Nothing to show yet: the first load from the conference is running.
    var isLoading: Bool { games.isEmpty && !usingLiveData && lastRefreshed == nil }

    /// A load finished without reaching the conference's site.
    var loadFailed: Bool { games.isEmpty && !usingLiveData && lastRefreshed != nil }

    var liveGames: [Game] { games.filter { $0.status == .live } }
    var upcoming: [Game] {
        games.filter { $0.status == .upcoming }.sorted { $0.date < $1.date }
    }
    var recentFinals: [Game] {
        games.filter { $0.status == .finished }.sorted { $0.date > $1.date }
    }
    var replays: [Game] {
        recentFinals.filter { $0.isWatchable }
    }

    /// The hero: the top Spotlight game — playoffs and in-season marquee
    /// sports lead, live games jump up, favorites get a boost.
    func featured(favorites: Set<String> = []) -> Game? {
        Spotlight.featured(games, favorites: favorites)
    }

    /// Playoff rows for Home ("NAIA Football Championship Series", …).
    var postseasonEvents: [PostseasonEvent] {
        Spotlight.postseasonEvents(games)
    }

    func games(for school: School) -> [Game] {
        games.filter { $0.involves(school.id) }
            .sorted { $0.date < $1.date }
    }

    func games(for sport: Sport) -> [Game] {
        games.filter { $0.sport == sport }.sorted { $0.date < $1.date }
    }

    // MARK: Live refresh

    /// Pull everything live from the conference site: the calendar JSON service
    /// (games, scores, video + stats links, school colors/logos), per-sport
    /// standings tables, and the news RSS. Sample data remains the fallback
    /// whenever the network or a feed lets us down.
    func refresh() async {
        let conference = self.conference
        let newsFetch = Task { try await FCSportsAPI.fetchNews(conference: conference) }
        defer { newsFetch.cancel() }

        if let feed = try? await FCSportsAPI.fetchCalendar(conference: conference) {
            let mapped = FeedMapper.mapCatalog(feed, base: schools, conference: conference)
            guard conference == self.conference else { return }  // switched meanwhile
            // An empty schedule is real news (off-season) unless sample
            // games are standing in, which it shouldn't wipe out.
            if !mapped.games.isEmpty || !Edition.sampleGames {
                schools = mapped.schools
                games = mapped.games
                usingLiveData = true
                await refreshStandings()
            }
        }

        // In-app stream overrides: streams.json maps HLS URLs onto games.
        if let map = try? await FCSportsAPI.fetchStreamMap(), conference == self.conference {
            games = map.apply(to: games)
        }

        await refreshLiveScores()

        if let items = try? await newsFetch.value, !items.isEmpty, conference == self.conference {
            news = items
        }
        guard conference == self.conference else { return }
        lastRefreshed = Date()
    }

    /// Real score + clock for in-progress games from SIDEARM Stats, so cards
    /// and the hero show the live score instead of "In Progress".
    func refreshLiveScores() async {
        let conference = self.conference
        let candidates = games.filter { $0.status == .live && $0.hasLiveStats }
        guard !candidates.isEmpty else { return }
        let results = await withTaskGroup(of: (String, LiveGameStats?).self) { group in
            for game in candidates {
                group.addTask { (game.id, await SidearmLiveStats.fetch(for: game)) }
            }
            var out: [String: LiveGameStats] = [:]
            for await (id, stats) in group { if let stats { out[id] = stats } }
            return out
        }
        guard !results.isEmpty, conference == self.conference else { return }
        games = games.map { game in results[game.id]?.apply(to: game) ?? game }
    }

    /// Latest copy of a game (live score overlays land here).
    func current(_ game: Game) -> Game {
        games.first { $0.id == game.id } ?? game
    }

    /// Both games of a women's/men's doubleheader (tip-off order), or nil.
    func doubleheader(for game: Game) -> [Game]? {
        Doubleheader.pair(for: game, in: games)
    }

    /// Every sport the conference keeps standings for (spring sports show
    /// last season's final table), in-season sports first.
    private func refreshStandings() async {
        let conference = self.conference
        let schools = self.schools
        let now = Date()
        let order = conference.standingsSports.sorted {
            $0.prominence * $0.seasonPhase(on: now).weight > $1.prominence * $1.seasonPhase(on: now).weight
        }
        let fetched = await withTaskGroup(of: (Int, StandingsTable?).self) { group in
            for (i, sport) in order.enumerated() {
                group.addTask {
                    guard let html = try? await FCSportsAPI.fetchStandingsHTML(conference: conference, sport: sport)
                    else { return (i, nil) }
                    return (i, StandingsParser.parse(html: html, sport: sport, schools: schools, conference: conference))
                }
            }
            var out: [Int: StandingsTable] = [:]
            for await (i, table) in group { if let table { out[i] = table } }
            return out
        }
        let tables = fetched.keys.sorted().compactMap { fetched[$0] }
        guard !tables.isEmpty, conference == self.conference else { return }
        standings = tables

        // Carry national ranks from the standings onto scoreboard rows.
        var ranks: [String: Int] = [:]  // "sport|schoolID" → rank
        for table in tables {
            for row in table.rows {
                if let rank = row.rank { ranks["\(table.sport.rawValue)|\(row.school.id)"] = rank }
            }
        }
        games = games.map { game in
            var g = game
            g.home.rank = ranks["\(g.sport.rawValue)|\(g.home.school.id)"] ?? g.home.rank
            g.away.rank = ranks["\(g.sport.rawValue)|\(g.away.school.id)"] ?? g.away.rank
            return g
        }
    }
}

// MARK: - Conference site endpoints (SIDEARM: fcsports.org, cascadeconference.org, …)

enum FCSportsAPI {
    static let base = Conferences.frontier.baseURL

    private static func fetch(_ url: URL) async throws -> Data {
        var request = URLRequest(url: url)
        request.timeoutInterval = 12
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse, http.statusCode == 200 else {
            throw URLError(.badServerResponse)
        }
        return data
    }

    /// Homestand's calendar relay (server/ in the repo, a Cloudflare Worker).
    /// It asks each conference site at most once a minute for every app user,
    /// instead of every phone asking every 90 seconds. nil = ask the
    /// conference site directly. Keep in step with Android's FCSportsAPI.RELAY.
    static let relay: URL? = URL(string: "https://homestand-feeds.homestand-feeds.workers.dev")

    /// All games for every sport and school: two weeks back, four weeks out.
    /// From the relay when it answers, else straight from the conference site.
    static func fetchCalendar(conference: Conference = Conferences.frontier, now: Date = Date()) async throws -> [FeedGame] {
        if let relay, let data = try? await fetch(relay.appending(path: "calendar/\(conference.id)")) {
            switch conference.platform {
            case .sidearm:
                if let games = try? JSONDecoder().decode([FeedGame].self, from: data) { return games }
            case .presto:
                // The relay serves the sports' iCalendar feeds one after another.
                let text = String(decoding: data, as: UTF8.self)
                if text.hasPrefix("BEGIN:VCALENDAR") { return prestoGames(text, conference: conference, now: now) }
            }
        }
        return try await fetchCalendarDirect(conference: conference, now: now)
    }

    private static func prestoGames(_ ics: String, conference: Conference, now: Date) -> [FeedGame] {
        PrestoCalendar.feedGames(from: ics, conference: conference,
                                 schools: SampleData.set(for: conference).schools, now: now)
    }

    /// Note the service quirk: `school_id` must be literal 0, never empty.
    static func fetchCalendarDirect(conference: Conference, now: Date = Date()) async throws -> [FeedGame] {
        if conference.platform == .presto { return try await fetchPrestoDirect(conference: conference, now: now) }
        let day = DateFormatter()
        day.locale = Locale(identifier: "en_US_POSIX")
        day.dateFormat = "yyyy-MM-dd"
        day.timeZone = conference.timeZone
        let start = day.string(from: now.addingTimeInterval(-14 * 86400))
        let end = day.string(from: now.addingTimeInterval(28 * 86400))

        var components = URLComponents(url: conference.baseURL.appending(path: "services/responsive-calendar.ashx"),
                                       resolvingAgainstBaseURL: false)!
        components.queryItems = [
            URLQueryItem(name: "start", value: start),
            URLQueryItem(name: "end", value: "\(end) 23:59:59"),
            URLQueryItem(name: "sport_id", value: "0"),
            URLQueryItem(name: "school_id", value: "0"),
        ]
        let data = try await fetch(components.url!)
        return try JSONDecoder().decode([FeedGame].self, from: data)
    }

    /// A PrestoSports conference's sport feeds, read one at a time, at most
    /// every 10 minutes per conference (PrestoCalendar.cache).
    static func fetchPrestoDirect(conference: Conference, now: Date = Date()) async throws -> [FeedGame] {
        if let cached = PrestoCalendar.cache.text(for: conference.id) {
            return prestoGames(cached, conference: conference, now: now)
        }
        var feeds: [String] = []
        for sport in conference.prestoSports {
            guard let url = PrestoCalendar.url(for: sport, conference: conference, now: now),
                  let data = try? await fetch(url) else { continue }
            let text = String(decoding: data, as: UTF8.self)
            if text.hasPrefix("BEGIN:VCALENDAR") { feeds.append(text) }
        }
        guard !feeds.isEmpty else { throw URLError(.badServerResponse) }
        let text = feeds.joined(separator: "\r\n")
        PrestoCalendar.cache.store(text, for: conference.id)
        return prestoGames(text, conference: conference, now: now)
    }

    /// Conference standings page for one sport (HTML, parsed by StandingsParser).
    static func fetchStandingsHTML(conference: Conference = Conferences.frontier, sport: Sport) async throws -> String {
        guard let path = conference.standingsPath(for: sport) else { throw URLError(.unsupportedURL) }
        var components = URLComponents(url: conference.baseURL.appending(path: "standings.aspx"),
                                       resolvingAgainstBaseURL: false)!
        components.queryItems = [URLQueryItem(name: "path", value: path)]
        let data = try await fetch(components.url!)
        return String(decoding: data, as: UTF8.self)
    }

    /// News via the site's RSS feed (Conference.newsURL).
    static func fetchNews(conference: Conference = Conferences.frontier) async throws -> [NewsItem] {
        let data = try await fetch(conference.newsURL)
        return RSSParser.parse(data: data)
    }

    /// Direct-stream overrides, edited in the GitHub repo (streams.json).
    static let streamMapURL =
        URL(string: "https://raw.githubusercontent.com/natelarsonmt-design/fc-live/main/streams.json")!

    static func fetchStreamMap() async throws -> StreamMap {
        let data = try await fetch(streamMapURL)
        return try JSONDecoder().decode(StreamMap.self, from: data)
    }
}

// MARK: - Minimal RSS parser (PrestoSports news feeds)

final class RSSParser: NSObject, XMLParserDelegate {
    private var items: [NewsItem] = []
    private var currentElement = ""
    private var title = ""
    private var link = ""
    private var pubDate = ""
    private var description_ = ""
    private var inItem = false

    static func parse(data: Data) -> [NewsItem] {
        let parser = RSSParser()
        let xml = XMLParser(data: data)
        xml.delegate = parser
        xml.parse()
        return parser.items
    }

    func parser(_ parser: XMLParser, didStartElement elementName: String,
                namespaceURI: String?, qualifiedName qName: String?,
                attributes attributeDict: [String: String] = [:]) {
        currentElement = elementName
        if elementName == "item" {
            inItem = true
            title = ""; link = ""; pubDate = ""; description_ = ""
        }
    }

    func parser(_ parser: XMLParser, foundCharacters string: String) {
        guard inItem else { return }
        switch currentElement {
        case "title": title += string
        case "link": link += string
        case "pubDate": pubDate += string
        case "description": description_ += string
        default: break
        }
    }

    func parser(_ parser: XMLParser, didEndElement elementName: String,
                namespaceURI: String?, qualifiedName qName: String?) {
        guard elementName == "item" else { return }
        inItem = false
        let cleanTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanTitle.isEmpty else { return }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "E, d MMM yyyy HH:mm:ss Z"
        let date = formatter.date(from: pubDate.trimmingCharacters(in: .whitespacesAndNewlines)) ?? Date()
        items.append(
            NewsItem(
                id: link.isEmpty ? cleanTitle : link,
                headline: cleanTitle,
                sport: Self.guessSport(from: cleanTitle),
                date: date,
                summary: description_
                    .replacingOccurrences(of: "<[^>]+>", with: "", options: .regularExpression)
                    .trimmingCharacters(in: .whitespacesAndNewlines),
                link: URL(string: link.trimmingCharacters(in: .whitespacesAndNewlines))
            )
        )
    }

    static func guessSport(from headline: String) -> Sport? {
        let h = headline.lowercased()
        if h.contains("football") { return .football }
        if h.contains("women's basketball") { return .womensBasketball }
        if h.contains("men's basketball") || h.contains("basketball") { return .mensBasketball }
        if h.contains("beach volleyball") || h.contains("beach vb") { return .beachVolleyball }
        if h.contains("volleyball") { return .volleyball }
        if h.contains("soccer") { return h.contains("women") ? .womensSoccer : .mensSoccer }
        if h.contains("softball") { return .softball }
        if h.contains("baseball") { return .baseball }
        if h.contains("wrestl") { return h.contains("women") ? .womensWrestling : .wrestling }
        if h.contains("golf") { return h.contains("women") ? .womensGolf : .mensGolf }
        if h.contains("cross country") || " \(h) ".contains(" xc ") {
            switch gender(h) {
            case "w": return .womensCrossCountry
            case "m": return .mensCrossCountry
            default: return .crossCountry
            }
        }
        if h.contains("indoor"), h.contains("track") {
            switch gender(h) {
            case "w": return .womensIndoorTrack
            case "m": return .mensIndoorTrack
            default: return .trackAndField
            }
        }
        if h.contains("track") { return .trackAndField }
        return nil
    }

    /// "w" for a women's-only headline, "m" for men's-only, else nil.
    private static func gender(_ h: String) -> String? {
        let women = h.contains("women")
        let men = h.replacingOccurrences(of: "women's", with: "").contains("men's")
        if women && !men { return "w" }
        if men && !women { return "m" }
        return nil
    }
}
