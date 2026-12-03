import SwiftUI

@main
struct FCLiveApp: App {
    @StateObject private var model = AppModel()
    @StateObject private var favorites = FavoritesStore()
    @State private var showSplash = true

    var body: some Scene {
        WindowGroup {
            ZStack {
                RootView()
                    .environmentObject(model)
                    .environmentObject(favorites)

                if showSplash {
                    LaunchSplash { showSplash = false }
                        .zIndex(10)
                }
            }
            .preferredColorScheme(.dark)
            .background(FCTheme.background)
            .task {
                // Initial load, then keep scores fresh: every 90 seconds
                // while a game is live, every 10 minutes otherwise.
                while !Task.isCancelled {
                    await model.refresh()
                    let interval: UInt64 = model.liveGames.isEmpty ? 600 : 90
                    try? await Task.sleep(nanoseconds: interval * 1_000_000_000)
                }
            }
        }
    }
}

/// Launch: the Homestand lockup, then a zoom all the way through the home
/// plate into the Home screen.
struct LaunchSplash: View {
    var done: () -> Void
    @State private var zoom = false

    var body: some View {
        ZStack {
            FCTheme.background.ignoresSafeArea()

            VStack(spacing: 34) {
                BrandLockup(height: 150)
                Text(Brand.tagline.uppercased())
                    .font(.system(size: 22, weight: .semibold))
                    .kerning(4)
                    .foregroundStyle(FCTheme.textSecondary)
                    .opacity(zoom ? 0 : 1)
            }
            .scaleEffect(zoom ? 18 : 1, anchor: UnitPoint(x: 0.12, y: 0.42))
        }
        .opacity(zoom ? 0 : 1)
        .task {
            // Hold on the logo, then accelerate through it.
            try? await Task.sleep(nanoseconds: 1_200_000_000)
            withAnimation(.easeIn(duration: 0.7)) { zoom = true }
            try? await Task.sleep(nanoseconds: 750_000_000)
            done()
        }
    }
}
