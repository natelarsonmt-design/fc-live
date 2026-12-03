import Foundation
import Combine

/// A saved set of ids on this device: favorite schools ("My Teams") or
/// favorite conferences (the launch wheel).
@MainActor
final class FavoritesStore: ObservableObject {
    @Published private(set) var schoolIDs: Set<String>

    private let key: String

    init(key: String = "fclive.favorites") {
        self.key = key
        schoolIDs = Set(UserDefaults.standard.stringArray(forKey: key) ?? [])
    }

    /// Favorite conferences, shown first on the launch wheel.
    static func conferences() -> FavoritesStore { FavoritesStore(key: "homestand.favoriteConferences") }

    func contains(_ id: String) -> Bool { schoolIDs.contains(id) }

    func isFavorite(_ school: School) -> Bool {
        schoolIDs.contains(school.id)
    }

    func toggle(_ school: School) { toggle(id: school.id) }

    func toggle(id: String) {
        if schoolIDs.contains(id) {
            schoolIDs.remove(id)
        } else {
            schoolIDs.insert(id)
        }
        UserDefaults.standard.set(Array(schoolIDs).sorted(), forKey: key)
    }

    /// Sort favorites first (for rows and the scoreboard).
    func prioritized(_ games: [Game]) -> [Game] {
        games.sorted { a, b in
            let aFav = involvesFavorite(a), bFav = involvesFavorite(b)
            if aFav != bFav { return aFav }
            return a.date < b.date
        }
    }

    func involvesFavorite(_ game: Game) -> Bool {
        schoolIDs.contains(game.home.school.id) || schoolIDs.contains(game.away.school.id)
    }
}
