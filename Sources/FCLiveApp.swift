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

/// Launch: the conference wagon logo, then a zoom all the way through it
/// into the Home screen.
struct LaunchSplash: View {
    var done: () -> Void
    @State private var zoom = false

    var body: some View {
        ZStack {
            FCTheme.background.ignoresSafeArea()

            AsyncImage(url: FCTheme.conferenceLogoURL) { phase in
                if let image = phase.image {
                    image
                        .resizable()
                        .scaledToFit()
                        .padding(30)
                        .background(RoundedRectangle(cornerRadius: 26).fill(Color.white))
                } else {
                    ZStack {
                        RoundedRectangle(cornerRadius: 26)
                            .fill(LinearGradient(colors: [FCTheme.gold, FCTheme.gold.opacity(0.7)],
                                                 startPoint: .top, endPoint: .bottom))
                        Text("FC")
                            .font(.system(size: 150, weight: .black, design: .rounded))
                            .foregroundStyle(FCTheme.background)
                    }
                }
            }
            .frame(width: 560, height: 410)
            .scaleEffect(zoom ? 18 : 1)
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
