import SwiftUI

// MARK: - Poster-style game card (Plex "Continue Watching" proportions)

struct GameCard: View {
    let game: Game
    @EnvironmentObject private var favorites: FavoritesStore

    var body: some View {
        VStack(spacing: 0) {
            artwork
            footer
        }
        .frame(width: 320)
        .background(FCTheme.surface)
        .clipShape(RoundedRectangle(cornerRadius: 18))
    }

    private var artwork: some View {
        ZStack {
            LinearGradient(
                colors: [game.away.school.color, game.home.school.color],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .overlay(Color.black.opacity(0.25))

            VStack(spacing: 18) {
                teamLine(game.away)
                HStack(spacing: 10) {
                    Rectangle().fill(.white.opacity(0.35)).frame(width: 40, height: 2)
                    Text(game.status == .upcoming ? "VS" : "–")
                        .font(.system(size: 20, weight: .bold))
                        .foregroundStyle(.white.opacity(0.7))
                    Rectangle().fill(.white.opacity(0.35)).frame(width: 40, height: 2)
                }
                teamLine(game.home)
            }
            .padding(.horizontal, 22)

            VStack {
                HStack {
                    if game.status == .live { LiveBadge(compact: true) }
                    Spacer()
                    if favorites.involvesFavorite(game) {
                        Image(systemName: "star.fill")
                            .font(.system(size: 20))
                            .foregroundStyle(FCTheme.gold)
                            .shadow(radius: 4)
                    }
                }
                Spacer()
            }
            .padding(14)
        }
        .frame(width: 320, height: 300)
        .clipped()
    }

    private func teamLine(_ side: GameTeamSide) -> some View {
        HStack(spacing: 14) {
            SchoolBadge(school: side.school, size: 56)
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 8) {
                    if let rank = side.rank {
                        Text("#\(rank)")
                            .font(.system(size: 17, weight: .bold))
                            .foregroundStyle(FCTheme.gold)
                    }
                    Text(side.school.abbreviation)
                        .font(.system(size: 26, weight: .heavy))
                        .foregroundStyle(.white)
                }
                if let record = side.record {
                    Text(record)
                        .font(.system(size: 16))
                        .foregroundStyle(.white.opacity(0.75))
                }
            }
            Spacer(minLength: 0)
            if let score = side.score {
                Text("\(score)")
                    .font(.system(size: 40, weight: .black, design: .rounded))
                    .foregroundStyle(.white)
                    .monospacedDigit()
            }
        }
    }

    private var footer: some View {
        HStack(spacing: 10) {
            Image(systemName: game.sport.icon)
                .font(.system(size: 18))
                .foregroundStyle(FCTheme.gold)
            Text(footerText)
                .font(.system(size: 19, weight: .semibold))
                .lineLimit(1)
            Spacer(minLength: 0)
            if game.isWatchable {
                Image(systemName: "play.circle.fill")
                    .font(.system(size: 20))
                    .foregroundStyle(FCTheme.textSecondary)
            }
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 14)
        .foregroundStyle(.white)
    }

    private var footerText: String {
        switch game.status {
        case .live: return game.period ?? "Live"
        case .finished: return "Final · \(game.date.formatted(.dateTime.month(.abbreviated).day()))"
        case .upcoming:
            let day = game.date.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day())
            let time = game.date.formatted(.dateTime.hour().minute())
            return "\(day) · \(time)"
        }
    }
}

// MARK: - Horizontal row of game cards

struct GameRow: View {
    let title: String
    let games: [Game]
    var accent: Color = .white

    var body: some View {
        if !games.isEmpty {
            VStack(alignment: .leading, spacing: 18) {
                Text(title)
                    .font(.system(size: 34, weight: .bold))
                    .foregroundStyle(accent)
                    .padding(.leading, 4)
                ScrollView(.horizontal, showsIndicators: false) {
                    LazyHStack(spacing: 32) {
                        ForEach(games) { game in
                            GameLink(game: game) {
                                GameCard(game: game)
                            }
                        }
                    }
                    .padding(.vertical, 20)
                    .padding(.horizontal, 4)
                }
            }
        }
    }
}

// MARK: - News card

struct NewsCard: View {
    let item: NewsItem

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                if let sport = item.sport {
                    Image(systemName: sport.icon)
                        .font(.system(size: 16))
                        .foregroundStyle(FCTheme.gold)
                    Text(sport.rawValue.uppercased())
                        .font(.system(size: 15, weight: .bold))
                        .kerning(1)
                        .foregroundStyle(FCTheme.gold)
                }
                Spacer(minLength: 0)
                Text(item.date.formatted(.dateTime.month(.abbreviated).day()))
                    .font(.system(size: 15))
                    .foregroundStyle(FCTheme.textSecondary)
            }
            Text(item.headline)
                .font(.system(size: 22, weight: .bold))
                .lineLimit(4)
                .multilineTextAlignment(.leading)
            Spacer(minLength: 0)
            Text(item.summary)
                .font(.system(size: 17))
                .foregroundStyle(FCTheme.textSecondary)
                .lineLimit(2)
                .multilineTextAlignment(.leading)
        }
        .padding(22)
        .frame(width: 460, height: 240, alignment: .topLeading)
        .background(FCTheme.surface)
        .clipShape(RoundedRectangle(cornerRadius: 18))
        .foregroundStyle(.white)
    }
}
