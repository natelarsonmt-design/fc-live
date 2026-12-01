import SwiftUI

struct ScoresView: View {
    var body: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(alignment: .leading, spacing: 28) {
                Text("Scores")
                    .font(.system(size: 44, weight: .heavy))
                    .padding(.top, 40)
                ScoresContent()
            }
            .padding(.horizontal, 60)
            .padding(.bottom, 80)
        }
        .gameDestinations()
    }
}

/// Scoreboard content, shared by the Scores screen and the Home tab.
struct ScoresContent: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var favorites: FavoritesStore
    @State private var sportFilter: Sport?

    var body: some View {
        VStack(alignment: .leading, spacing: 30) {
            // sport filter pills
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 14) {
                    Button("All Sports") { sportFilter = nil }
                        .buttonStyle(PillTabStyle(selected: sportFilter == nil))
                    ForEach(activeSports) { sport in
                        Button(sport.rawValue) { sportFilter = sport }
                            .buttonStyle(PillTabStyle(selected: sportFilter == sport))
                    }
                }
                .padding(.vertical, 10)
            }
            .focusSection()

            ForEach(sections) { section in
                VStack(alignment: .leading, spacing: 16) {
                    Text(section.title)
                        .font(.system(size: 30, weight: .bold))
                        .foregroundStyle(section.accent)
                    LazyVStack(spacing: 18) {
                        ForEach(section.games) { game in
                            GameLink(game: game) {
                                ScoreboardRow(game: game)
                            }
                        }
                    }
                }
            }
        }
        .padding(.horizontal, 4)
    }

    private var activeSports: [Sport] {
        var seen: [Sport] = []
        for g in model.games where !seen.contains(g.sport) { seen.append(g.sport) }
        return seen
    }

    private func filtered(_ games: [Game]) -> [Game] {
        favorites.prioritized(games.filter { sportFilter == nil || $0.sport == sportFilter })
    }

    private struct ScoreSection: Identifiable {
        let title: String
        let accent: Color
        let games: [Game]
        var id: String { title }
    }

    private var sections: [ScoreSection] {
        [
            ScoreSection(title: "Live", accent: FCTheme.live, games: filtered(model.liveGames)),
            ScoreSection(title: "Upcoming", accent: .white, games: filtered(model.upcoming)),
            ScoreSection(title: "Final", accent: .white, games: filtered(model.recentFinals)),
        ].filter { !$0.games.isEmpty }
    }
}

/// Full-width scoreboard row (ESPN scoreboard style, Plex dark surface).
struct ScoreboardRow: View {
    let game: Game

    var body: some View {
        HStack(spacing: 24) {
            Image(systemName: game.sport.icon)
                .font(.system(size: 26))
                .foregroundStyle(FCTheme.gold)
                .frame(width: 44)

            VStack(alignment: .leading, spacing: 10) {
                teamRow(game.away)
                teamRow(game.home)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            VStack(alignment: .trailing, spacing: 6) {
                switch game.status {
                case .live:
                    LiveBadge(compact: true)
                    Text(game.period ?? "")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(FCTheme.gold)
                case .upcoming:
                    Text(game.date.formatted(.dateTime.weekday(.abbreviated).month().day()))
                        .font(.system(size: 20, weight: .bold))
                    Text(game.date.formatted(.dateTime.hour().minute()))
                        .font(.system(size: 19))
                        .foregroundStyle(FCTheme.textSecondary)
                case .finished:
                    Text("FINAL")
                        .font(.system(size: 20, weight: .heavy))
                        .foregroundStyle(FCTheme.textSecondary)
                }
                if game.isWatchable && game.status != .upcoming {
                    Label(game.status == .live ? "Watch" : "Replay", systemImage: "play.fill")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(FCTheme.sky)
                }
            }
            .frame(width: 240, alignment: .trailing)
        }
        .padding(.horizontal, 28)
        .padding(.vertical, 20)
        .frame(maxWidth: .infinity)
        .background(FCTheme.surface)
        .clipShape(RoundedRectangle(cornerRadius: 18))
        .foregroundStyle(.white)
    }

    private func teamRow(_ side: GameTeamSide) -> some View {
        HStack(spacing: 14) {
            SchoolBadge(school: side.school, size: 44)
            if let rank = side.rank {
                Text("#\(rank)")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundStyle(FCTheme.gold)
            }
            Text(side.school.name)
                .font(.system(size: 24, weight: .semibold))
            if let record = side.record {
                Text("(\(record))")
                    .font(.system(size: 18))
                    .foregroundStyle(FCTheme.textSecondary)
            }
            Spacer(minLength: 0)
            if let score = side.score {
                Text("\(score)")
                    .font(.system(size: 30, weight: .black, design: .rounded))
                    .monospacedDigit()
            }
        }
    }
}
