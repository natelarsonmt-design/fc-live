import Foundation
import Combine

/// "My Teams" — persisted favorite schools.
@MainActor
final class FavoritesStore: ObservableObject {
    @Published private(set) var schoolIDs: Set<String>

    private static let key = "fclive.favorites"

    init() {
        let saved = UserDefaults.standard.stringArray(forKey: Self.key) ?? []
        schoolIDs = Set(saved)
    }

    func isFavorite(_ school: School) -> Bool {
        schoolIDs.contains(school.id)
    }

    func toggle(_ school: School) {
        if schoolIDs.contains(school.id) {
            schoolIDs.remove(school.id)
        } else {
            schoolIDs.insert(school.id)
        }
        UserDefaults.standard.set(Array(schoolIDs).sorted(), forKey: Self.key)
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
