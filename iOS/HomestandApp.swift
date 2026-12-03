import SwiftUI
import AVFoundation

/// Homestand Live for iPhone and iPad. Shares models, feeds and the data
/// service with the Apple TV app (Shared/); everything here is phone/tablet
/// UI. Watching is built around AirPlay: start a game on the phone, send it
/// to the TV, keep the scores and stats in your hand.
@main
struct HomestandApp: App {
    @StateObject private var model = AppModel()
    @StateObject private var favorites = FavoritesStore()
    @State private var showSplash = true

    init() {
        // Playback category: video keeps playing (and AirPlaying) with the
        // ringer switch off and while the phone is locked.
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .moviePlayback)
    }

    var body: some Scene {
        WindowGroup {
            ZStack {
                RootTabs()
                    .environmentObject(model)
                    .environmentObject(favorites)

                if showSplash {
                    PhoneSplash { showSplash = false }
                        .zIndex(10)
                }
            }
            .preferredColorScheme(.dark)
            .tint(FCTheme.gold)
            .task {
                // Same cadence as Apple TV: every 90 s while a game is live,
                // every 10 minutes otherwise.
                while !Task.isCancelled {
                    await model.refresh()
                    let interval: UInt64 = model.liveGames.isEmpty ? 600 : 90
                    try? await Task.sleep(nanoseconds: interval * 1_000_000_000)
                }
            }
        }
    }
}

/// Launch: the lockup, then a zoom through the home plate into Home
/// (the same motion as the Apple TV app, sized for a phone).
struct PhoneSplash: View {
    var done: () -> Void
    @State private var zoom = false

    var body: some View {
        ZStack {
            FCTheme.background.ignoresSafeArea()
            VStack(spacing: 16) {
                BrandLockup(height: 52)
                Text(Brand.tagline.uppercased())
                    .font(.system(size: 11, weight: .semibold))
                    .kerning(2)
                    .foregroundStyle(FCTheme.textSecondary)
                    .opacity(zoom ? 0 : 1)
            }
            .scaleEffect(zoom ? 18 : 1, anchor: UnitPoint(x: 0.12, y: 0.42))
        }
        .opacity(zoom ? 0 : 1)
        .task {
            try? await Task.sleep(nanoseconds: 1_000_000_000)
            withAnimation(.easeIn(duration: 0.6)) { zoom = true }
            try? await Task.sleep(nanoseconds: 650_000_000)
            done()
        }
    }
}

struct RootTabs: View {
    var body: some View {
        TabView {
            NavigationStack { HomeScreen().phoneDestinations() }
                .tabItem { Label("Home", systemImage: "house.fill") }
            NavigationStack { ScoresScreen().phoneDestinations() }
                .tabItem { Label("Scores", systemImage: "sportscourt.fill") }
            NavigationStack { StandingsScreen().phoneDestinations() }
                .tabItem { Label("Standings", systemImage: "list.number") }
            NavigationStack { NewsScreen().phoneDestinations() }
                .tabItem { Label("News", systemImage: "newspaper.fill") }
            NavigationStack { TeamsScreen().phoneDestinations() }
                .tabItem { Label("My Teams", systemImage: "star.fill") }
        }
    }
}

extension View {
    /// Attach once per NavigationStack so games and stories push their pages.
    func phoneDestinations() -> some View {
        navigationDestination(for: Game.self) { game in
            GameScreen(game: game)
        }
        .navigationDestination(for: NewsItem.self) { item in
            StoryScreen(item: item)
        }
    }

    /// The navy canvas behind every screen.
    func homestandCanvas() -> some View {
        scrollContentBackground(.hidden)
            .background(FCTheme.background.ignoresSafeArea())
    }
}
