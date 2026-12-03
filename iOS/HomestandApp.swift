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
        PhoneAudio.useForLaunch()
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

/// Audio session policy. Launch uses .ambient so the opening boom respects
/// the ring/silent switch and mixes with whatever is already playing. Video
/// switches to .playback so a game keeps playing (and AirPlaying) with the
/// switch off and while the phone is locked.
enum PhoneAudio {
    static func useForLaunch() {
        try? AVAudioSession.sharedInstance().setCategory(.ambient)
    }

    static func useForVideo() {
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playback, mode: .moviePlayback)
        try? session.setActive(true)
    }
}

/// The opening bass boom (iOS/Sounds/boom.m4a, synthesized for the app).
@MainActor
final class LaunchBoom {
    static let shared = LaunchBoom()
    private var player: AVAudioPlayer?

    func prepare() {
        guard player == nil, let url = Bundle.main.url(forResource: "boom", withExtension: "m4a") else { return }
        player = try? AVAudioPlayer(contentsOf: url)
        player?.volume = 1
        player?.prepareToPlay()
    }

    func play() {
        prepare()
        player?.currentTime = 0
        player?.play()
    }
}

/// Launch: the logo punches in, then a bass boom (with a heavy haptic) as
/// the camera zooms through the home plate into Home. The same motion as
/// the Apple TV app, sized for a phone.
struct PhoneSplash: View {
    var done: () -> Void
    @State private var shown = false
    @State private var zoom = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            FCTheme.background.ignoresSafeArea()
            VStack(spacing: 18) {
                BrandLockup(height: 64)
                Text(Brand.tagline.uppercased())
                    .font(.system(size: 11, weight: .semibold))
                    .kerning(2)
                    .foregroundStyle(FCTheme.textSecondary)
                    .opacity(zoom ? 0 : 1)
            }
            .padding(.horizontal, 24)
            .scaleEffect(zoom ? (reduceMotion ? 1 : 22) : (shown ? 1 : 0.82),
                         anchor: UnitPoint(x: 0.14, y: 0.42))
            .opacity(shown ? 1 : 0)
        }
        .opacity(zoom ? 0 : 1)
        .task {
            LaunchBoom.shared.prepare()
            withAnimation(.spring(response: 0.45, dampingFraction: 0.75)) { shown = true }
            try? await Task.sleep(nanoseconds: 950_000_000)
            LaunchBoom.shared.play()
            UIImpactFeedbackGenerator(style: .heavy).impactOccurred()
            withAnimation(.easeIn(duration: reduceMotion ? 0.35 : 0.7)) { zoom = true }
            try? await Task.sleep(nanoseconds: 750_000_000)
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
