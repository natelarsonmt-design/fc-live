import SwiftUI

enum Destination: Hashable {
    case home
    case search
    case scores
    case standings
    case news
    case sport(Sport)
    case school(School)
    case settings
}

struct RootView: View {
    @State private var destination: Destination = .home

    private enum FocusArea: Hashable { case sidebar, content }
    @FocusState private var focusArea: FocusArea?

    private var sidebarFocused: Bool { focusArea == .sidebar }

    var body: some View {
        ZStack(alignment: .leading) {
            // The expanded sidebar overlaps the content, which would trap
            // focus in it: the engine finds no candidate strictly to the
            // right. Making the content a focus section of its own keeps it
            // reachable despite the overlap.
            content
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .padding(.leading, 110) // room for the collapsed rail
                .blur(radius: sidebarFocused ? 18 : 0)
                .animation(.easeOut(duration: 0.2), value: sidebarFocused)
                .focusSection()
                .focused($focusArea, equals: .content)

            SidebarView(destination: $destination, expanded: sidebarFocused)
                .focusSection()
                .focused($focusArea, equals: .sidebar)
                .zIndex(1)
        }
        .background(FCTheme.background.ignoresSafeArea())
        // Launch focus goes to the page, not the sidebar, so the app opens
        // onto the Home hero instead of the expanded sidebar.
        .defaultFocus($focusArea, .content)
        .onChange(of: destination) { _, _ in
            // Picking a sidebar item hands focus to the page it opened.
            focusArea = .content
        }
    }

    @ViewBuilder
    private var content: some View {
        switch destination {
        case .home: NavigationStack { HomeView() }
        case .search: NavigationStack { SearchView() }
        case .scores: NavigationStack { ScoresView() }
        case .standings: NavigationStack { StandingsView() }
        case .news: NavigationStack { NewsView() }
        case .sport(let sport): NavigationStack { SportView(sport: sport) }
        case .school(let school): NavigationStack { SchoolView(school: school) }
        case .settings: NavigationStack { SettingsView() }
        }
    }
}

/// Shared destination for pushing game detail pages.
struct GameLink<Label: View>: View {
    let game: Game
    @ViewBuilder var label: () -> Label

    var body: some View {
        NavigationLink(value: game) { label() }
            .buttonStyle(.card)
    }
}

extension View {
    /// Attach once per NavigationStack so Game values resolve to detail pages.
    func gameDestinations() -> some View {
        navigationDestination(for: Game.self) { game in
            GameDetailView(game: game)
        }
        .navigationDestination(for: NewsItem.self) { item in
            NewsDetailView(item: item)
        }
    }
}
