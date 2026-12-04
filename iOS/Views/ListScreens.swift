import SwiftUI

// MARK: - Scores

/// Every game by day, today first in view; filter by sport.
struct ScoresScreen: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var favorites: FavoritesStore
    @State private var sport: Sport?

    private struct Day: Identifiable {
        let date: Date
        let games: [Game]
        var id: Date { date }
    }

    private var days: [Day] {
        let cal = Calendar.current
        let filtered = model.games.filter { sport == nil || $0.sport == sport }
        let groups = Dictionary(grouping: filtered) { cal.startOfDay(for: $0.date) }
        return groups.keys.sorted().map { Day(date: $0, games: favorites.prioritized(groups[$0] ?? [])) }
    }

    private var sportsInData: [Sport] {
        Sport.allCases.filter { s in model.games.contains { $0.sport == s } }
    }

    var body: some View {
        ScrollViewReader { proxy in
            List {
                if days.isEmpty {
                    LoadStatus(empty: "No games scheduled right now.")
                        .listRowBackground(Color.clear)
                        .listRowInsets(EdgeInsets())
                }
                ForEach(days) { day in
                    Section {
                        ForEach(day.games) { game in
                            NavigationLink(value: game) { GameRow(game: model.current(game)) }
                        }
                    } header: {
                        Text(Self.title(for: day.date))
                    }
                    .id(day.id)
                }
            }
            .listStyle(.insetGrouped)
            .homestandCanvas()
            .refreshable { await model.refresh() }
            .onAppear {
                let today = Calendar.current.startOfDay(for: Date())
                if let target = days.first(where: { $0.date >= today })?.id ?? days.last?.id {
                    proxy.scrollTo(target, anchor: .top)
                }
            }
        }
        .navigationTitle("Scores")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Picker("Sport", selection: $sport) {
                        Text("All sports").tag(Sport?.none)
                        ForEach(sportsInData) { s in
                            Label(s.rawValue, systemImage: s.icon).tag(Sport?.some(s))
                        }
                    }
                } label: {
                    Label(sport?.rawValue ?? "All sports", systemImage: "line.3.horizontal.decrease.circle")
                }
            }
        }
    }

    static func title(for day: Date) -> String {
        let cal = Calendar.current
        if cal.isDateInToday(day) { return "Today" }
        if cal.isDateInYesterday(day) { return "Yesterday" }
        if cal.isDateInTomorrow(day) { return "Tomorrow" }
        return day.formatted(.dateTime.weekday(.wide).month(.abbreviated).day())
    }
}

// MARK: - Standings

struct StandingsScreen: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var favorites: FavoritesStore
    @State private var selection = 0

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if model.standings.isEmpty {
                    LoadStatus(empty: "Standings aren't posted yet.")
                        .padding(.horizontal)
                }
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(Array(model.standings.enumerated()), id: \.offset) { index, table in
                            Button {
                                selection = index
                            } label: {
                                Text(table.sport.rawValue)
                                    .font(.subheadline.weight(.semibold))
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 8)
                                    .foregroundStyle(selection == index ? Color.black : Color.white)
                                    .background(selection == index ? FCTheme.gold : FCTheme.surface,
                                                in: Capsule())
                            }
                        }
                    }
                    .padding(.horizontal)
                }
                if model.standings.indices.contains(selection) {
                    table(model.standings[selection])
                        .padding(.horizontal)
                }
            }
            .padding(.vertical)
        }
        .homestandCanvas()
        .refreshable { await model.refresh() }
        .navigationTitle("Standings")
    }

    private func table(_ table: StandingsTable) -> some View {
        VStack(alignment: .leading, spacing: 18) {
            Text("\(table.season) \(table.sport.rawValue)")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(FCTheme.textSecondary)
            ForEach(table.divisions, id: \.self) { division in
                VStack(alignment: .leading, spacing: 6) {
                    if !division.isEmpty {
                        Text("\(division) Division")
                            .font(.headline)
                            .foregroundStyle(FCTheme.gold)
                    }
                    HStack {
                        Spacer()
                        Text("CONF").frame(width: 52, alignment: .trailing)
                        Text("OVERALL").frame(width: 66, alignment: .trailing)
                    }
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(FCTheme.textSecondary)
                    .padding(.horizontal, 12)

                    ForEach(table.rows.filter { $0.division == division }) { row in
                        HStack(spacing: 10) {
                            SchoolBadge(school: row.school, size: 30)
                            if let rank = row.rank {
                                Text("#\(rank)")
                                    .font(.caption2.weight(.bold))
                                    .foregroundStyle(FCTheme.gold)
                            }
                            Text(row.school.name + (row.clinched ? " ✻" : ""))
                                .font(.subheadline.weight(.semibold))
                                .lineLimit(1)
                            if favorites.isFavorite(row.school) {
                                Image(systemName: "star.fill")
                                    .font(.caption2)
                                    .foregroundStyle(FCTheme.gold)
                            }
                            Spacer(minLength: 4)
                            Text(row.conferenceRecord).frame(width: 52, alignment: .trailing)
                            Text(row.overallRecord).frame(width: 66, alignment: .trailing)
                        }
                        .font(.subheadline.monospacedDigit())
                        .padding(.horizontal, 12)
                        .padding(.vertical, 9)
                        .background(FCTheme.surface, in: RoundedRectangle(cornerRadius: 10))
                    }
                }
            }
            Text(table.divisions.count > 1
                 ? "✻ clinched division · rankings are NAIA national polls"
                 : "✻ regular-season champion · rankings are NAIA national polls")
                .font(.caption)
                .foregroundStyle(FCTheme.textSecondary)
        }
    }
}

// MARK: - News

struct NewsScreen: View {
    @EnvironmentObject private var model: AppModel

    var body: some View {
        List {
            if model.news.isEmpty {
                LoadStatus(empty: "No stories right now.")
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
            }
            ForEach(model.news) { item in
                NavigationLink(value: item) { StoryRow(item: item) }
            }
        }
        .listStyle(.plain)
        .homestandCanvas()
        .refreshable { await model.refresh() }
        .navigationTitle("News")
    }
}

struct StoryRow: View {
    let item: NewsItem

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            if let sport = item.sport {
                Text(sport.rawValue.uppercased())
                    .font(.caption2.weight(.heavy))
                    .kerning(1)
                    .foregroundStyle(FCTheme.gold)
            }
            Text(item.headline)
                .font(.subheadline.weight(.semibold))
                .multilineTextAlignment(.leading)
                .lineLimit(3)
            Text(item.date.formatted(date: .abbreviated, time: .omitted))
                .font(.caption)
                .foregroundStyle(FCTheme.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, 6)
    }
}

struct StoryScreen: View {
    let item: NewsItem

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                StoryRow(item: item)
                Text(item.summary)
                    .font(.body)
                    .foregroundStyle(.white.opacity(0.85))
                if let link = item.link {
                    Link(destination: link) {
                        Label("Read the full story", systemImage: "safari")
                            .font(.headline)
                    }
                    .padding(.top, 6)
                }
            }
            .padding()
        }
        .homestandCanvas()
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - My Teams

struct TeamsScreen: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var favorites: FavoritesStore

    private var myGames: [Game] {
        model.games.filter { favorites.involvesFavorite($0) && $0.status != .finished }
            .sorted { $0.date < $1.date }
    }

    var body: some View {
        List {
            if !myGames.isEmpty {
                Section("Coming up") {
                    ForEach(myGames.prefix(8)) { game in
                        NavigationLink(value: game) { GameRow(game: model.current(game)) }
                    }
                }
            }
            Section {
                ForEach(fullMembers) { schoolRow($0) }
            } header: {
                Text("Pick your teams · \(model.conference.shortName)")
            }
            if !affiliates.isEmpty {
                Section {
                    ForEach(affiliates) { schoolRow($0) }
                } header: {
                    Text(model.conference.affiliateLabel)
                } footer: {
                    Text("Your teams come first on Home and Scores. They're saved on this device only.")
                }
            }
            Section("About") {
                LabeledContent("Data", value: model.usingLiveData ? "Live from \(model.conference.host)"
                               : Edition.sampleGames ? "Sample games" : "Not loaded yet")
                if let refreshed = model.lastRefreshed {
                    LabeledContent("Updated", value: refreshed.formatted(date: .omitted, time: .shortened))
                }
                Link("Support", destination: URL(string: "https://homestandlive.com/support.html")!)
                Link("Privacy Policy", destination: URL(string: "https://homestandlive.com/privacy.html")!)
                Text(Brand.disclaimer)
                    .font(.footnote)
                    .foregroundStyle(FCTheme.textSecondary)
            }
        }
        .listStyle(.insetGrouped)
        .homestandCanvas()
        .navigationTitle("My Teams")
    }

    /// Full members play every sport; affiliates play only some (Frontier
    /// football, Cascade soccer).
    private var fullMembers: [School] {
        model.schools.filter { model.conference.fullMembers.contains($0.id) }
    }

    private var affiliates: [School] {
        model.schools.filter { model.conference.affiliates[$0.id] != nil }
    }

    private func schoolRow(_ school: School) -> some View {
        Button {
            favorites.toggle(school)
        } label: {
            HStack(spacing: 12) {
                SchoolBadge(school: school, size: 34)
                VStack(alignment: .leading, spacing: 2) {
                    Text(school.name).font(.subheadline.weight(.semibold))
                    Text(school.nickname).font(.caption).foregroundStyle(FCTheme.textSecondary)
                }
                Spacer()
                Image(systemName: favorites.isFavorite(school) ? "star.fill" : "star")
                    .foregroundStyle(FCTheme.gold)
            }
        }
        .foregroundStyle(.white)
    }
}
