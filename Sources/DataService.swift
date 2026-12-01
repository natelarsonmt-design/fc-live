import Foundation
import Combine

/// App-wide data model. Loads the bundled sample data instantly, then
/// refreshes what it can from fcsports.org in the background.
@MainActor
final class AppModel: ObservableObject {
    @Published var games: [Game] = SampleData.allGames
    @Published var news: [NewsItem] = SampleData.news
    @Published var standings: [StandingsTable] = SampleData.standings
    @Published var lastRefreshed: Date?
    @Published var usingLiveData = false

    let schools = SampleData.schools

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

    /// The hero: a live game if one is on, otherwise the next big matchup.
    var featured: Game? {
        liveGames.first ?? upcoming.first ?? recentFinals.first
    }

    func games(for school: School) -> [Game] {
        games.filter { $0.home.school.id == school.id || $0.away.school.id == school.id }
            .sorted { $0.date < $1.date }
    }

    func games(for sport: Sport) -> [Game] {
        games.filter { $0.sport == sport }.sorted { $0.date < $1.date }
    }

    // MARK: Live refresh

    /// Pull fresh news from fcsports.org's story archive RSS. Schedule and
    /// standings parsing lands next — the feeds exist (calendar.aspx exposes
    /// RSS/ICS per sport); sample data remains the fallback throughout.
    func refresh() async {
        if let items = try? await FCSportsAPI.fetchNews(), !items.isEmpty {
            news = items
            usingLiveData = true
        }
        lastRefreshed = Date()
    }
}

// MARK: - fcsports.org endpoints

enum FCSportsAPI {
    static let base = URL(string: "https://fcsports.org")!

    /// News via the site's RSS archive (PrestoSports standard).
    static func fetchNews() async throws -> [NewsItem] {
        let url = base.appending(path: "rss.aspx")
        var request = URLRequest(url: url)
        request.timeoutInterval = 10
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse, http.statusCode == 200 else {
            throw URLError(.badServerResponse)
        }
        return RSSParser.parse(data: data)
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

    private static func guessSport(from headline: String) -> Sport? {
        let h = headline.lowercased()
        if h.contains("football") { return .football }
        if h.contains("women's basketball") { return .womensBasketball }
        if h.contains("men's basketball") || h.contains("basketball") { return .mensBasketball }
        if h.contains("volleyball") { return .volleyball }
        if h.contains("softball") { return .softball }
        if h.contains("baseball") { return .baseball }
        if h.contains("golf") { return h.contains("women") ? .womensGolf : .mensGolf }
        if h.contains("cross country") { return .crossCountry }
        if h.contains("track") { return .trackAndField }
        return nil
    }
}
