import SwiftUI

@main
struct FCLiveApp: App {
    @StateObject private var model = AppModel()
    @StateObject private var favorites = FavoritesStore()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(model)
                .environmentObject(favorites)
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
