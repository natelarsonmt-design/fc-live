import SwiftUI

// MARK: - Per-sport hub

struct SportView: View {
    let sport: Sport
    @EnvironmentObject private var model: AppModel

    var body: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(alignment: .leading, spacing: 36) {
                HStack(spacing: 18) {
                    Image(systemName: sport.icon)
                        .font(.system(size: 40))
                        .foregroundStyle(FCTheme.gold)
                    Text(sport.rawValue)
                        .font(.system(size: 44, weight: .heavy))
                }
                .padding(.top, 40)

                GameRow(title: "Live", games: games.filter { $0.status == .live }, accent: FCTheme.live)
                GameRow(title: "Upcoming", games: games.filter { $0.status == .upcoming })
                GameRow(title: "Results", games: games.filter { $0.status == .finished })

                if let table = model.standings.first(where: { $0.sport == sport }) {
                    StandingsTableView(table: table)
                }

                let stories = model.news.filter { $0.sport == sport }
                if !stories.isEmpty {
                    VStack(alignment: .leading, spacing: 18) {
                        Text("\(sport.rawValue) News")
                            .font(.system(size: 34, weight: .bold))
                            .foregroundStyle(.white)
                        ScrollView(.horizontal, showsIndicators: false) {
                            LazyHStack(spacing: 32) {
                                ForEach(stories) { item in
                                    NavigationLink(value: item) { NewsCard(item: item) }
                                        .buttonStyle(.card)
                                }
                            }
                            .padding(.vertical, 20)
                        }
                    }
                }
            }
            .padding(.horizontal, 60)
            .padding(.bottom, 80)
        }
        .gameDestinations()
    }

    private var games: [Game] { model.games(for: sport) }
}

// MARK: - Per-school hub

struct SchoolView: View {
    let school: School
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var favorites: FavoritesStore

    var body: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(alignment: .leading, spacing: 36) {
                header
                GameRow(title: "Live", games: games.filter { $0.status == .live }, accent: FCTheme.live)
                GameRow(title: "Schedule", games: games.filter { $0.status == .upcoming })
                GameRow(title: "Results", games: games.filter { $0.status == .finished })
            }
            .padding(.horizontal, 60)
            .padding(.bottom, 80)
        }
        .gameDestinations()
    }

    private var games: [Game] { model.games(for: school) }

    private var header: some View {
        HStack(spacing: 28) {
            SchoolBadge(school: school, size: 130)
            VStack(alignment: .leading, spacing: 8) {
                Text(school.name)
                    .font(.system(size: 52, weight: .heavy))
                Text(school.nickname)
                    .font(.system(size: 26, weight: .semibold))
                    .foregroundStyle(school.color == FCTheme.background ? FCTheme.gold : school.color)
            }
            Spacer()
            Button {
                favorites.toggle(school)
            } label: {
                Label(
                    favorites.isFavorite(school) ? "In My Teams" : "Add to My Teams",
                    systemImage: favorites.isFavorite(school) ? "star.fill" : "star"
                )
                .font(.system(size: 24, weight: .semibold))
            }
            .buttonStyle(.borderedProminent)
            .tint(favorites.isFavorite(school) ? FCTheme.gold : .gray.opacity(0.4))
        }
        .foregroundStyle(.white)
        .padding(.top, 40)
    }
}
