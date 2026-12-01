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
                    await model.refresh()
                }
        }
    }
}
