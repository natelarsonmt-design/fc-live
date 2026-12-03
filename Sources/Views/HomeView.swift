import SwiftUI

struct HomeView: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var favorites: FavoritesStore
    @State private var tab: HomeTab = .forYou

    enum HomeTab: String, CaseIterable {
        case forYou = "For You"
        case scores = "Scores"
        case news = "News"
    }

    var body: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(alignment: .leading, spacing: 28) {
                // Plex-style pill tabs
                HStack(spacing: 18) {
                    ForEach(HomeTab.allCases, id: \.self) { t in
                        Button(t.rawValue) { tab = t }
                            .buttonStyle(PillTabStyle(selected: tab == t))
                    }
                    Spacer()
                }
                .focusSection()
                .padding(.horizontal, 60)
                .padding(.top, 30)

                switch tab {
                case .forYou: forYou
                case .scores: ScoresContent()
                case .news: NewsContent()
                }
            }
            .padding(.bottom, 80)
        }
        .gameDestinations()
    }

    @ViewBuilder
    private var forYou: some View {
        let featured = model.featured(favorites: favorites.schoolIDs)
        if let featured {
            HeroSection(game: featured)
        }

        VStack(alignment: .leading, spacing: 40) {
            GameRow(title: "Live Now", games: model.liveGames, accent: FCTheme.live)

            // Playoffs get their own row while they're on.
            ForEach(model.postseasonEvents) { event in
                GameRow(title: event.name, games: event.games, accent: FCTheme.gold)
            }

            if !favorites.schoolIDs.isEmpty {
                GameRow(
                    title: "My Teams",
                    games: model.games.filter { favorites.involvesFavorite($0) && $0.status != .finished },
                    accent: FCTheme.gold
                )
            }

            GameRow(title: "Upcoming", games: upcomingBySpotlight)
            GameRow(title: "Replays", games: model.replays)

            VStack(alignment: .leading, spacing: 18) {
                Text("Top Stories")
                    .font(.system(size: 34, weight: .bold))
                    .padding(.leading, 4)
                ScrollView(.horizontal, showsIndicators: false) {
                    LazyHStack(spacing: 32) {
                        ForEach(model.news.prefix(8)) { item in
                            NavigationLink(value: item) {
                                NewsCard(item: item)
                            }
                            .buttonStyle(.card)
                        }
                    }
                    .padding(.vertical, 20)
                    .padding(.horizontal, 4)
                }
            }
        }
        .padding(.horizontal, 60)
    }

    /// The next ~10 days ranked by Spotlight (marquee games first), then the
    /// rest of the schedule by date.
    private var upcomingBySpotlight: [Game] {
        let upcoming = model.upcoming
        let ranked = Spotlight.ranked(upcoming, favorites: favorites.schoolIDs)
        let rankedIDs = Set(ranked.map(\.id))
        return ranked + upcoming.filter { !rankedIDs.contains($0.id) }
    }
}

struct PillTabStyle: ButtonStyle {
    let selected: Bool
    @Environment(\.isFocused) private var isFocused

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 24, weight: .semibold))
            .padding(.horizontal, 28)
            .padding(.vertical, 10)
            .foregroundStyle(isFocused ? FCTheme.background : .white)
            .background(
                Capsule().fill(
                    isFocused ? Color.white :
                        selected ? Color.white.opacity(0.18) : Color.white.opacity(0.06)
                )
            )
            .scaleEffect(isFocused ? 1.05 : 1)
            .animation(.easeOut(duration: 0.15), value: isFocused)
    }
}

// MARK: - Hero (Plex's big-title featured banner, as a game)

struct HeroSection: View {
    let game: Game
    @State private var showPlayer = false

    var body: some View {
        ZStack(alignment: .bottomLeading) {
            FCTheme.heroWash(game.home.school.color)
                .overlay(alignment: .topTrailing) {
                    HStack(spacing: 40) {
                        SchoolBadge(school: game.away.school, size: 220)
                            .opacity(0.35)
                        SchoolBadge(school: game.home.school, size: 280)
                            .opacity(0.4)
                    }
                    .padding(.trailing, 80)
                    .padding(.top, 30)
                }

            VStack(alignment: .leading, spacing: 20) {
                HStack(spacing: 18) {
                    if game.status == .live {
                        LiveBadge()
                    } else {
                        Text(game.status == .upcoming ? "UP NEXT" : "FINAL")
                            .font(.system(size: 20, weight: .heavy))
                            .kerning(3)
                            .foregroundStyle(FCTheme.gold)
                    }
                    if let event = game.postseason {
                        Label(event.uppercased(), systemImage: "trophy.fill")
                            .font(.system(size: 18, weight: .heavy))
                            .kerning(1.5)
                            .foregroundStyle(.white)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 7)
                            .background(Capsule().fill(Color.white.opacity(0.16)))
                    }
                }

                // Giant two-line matchup title, like DUNKIRK filling the hero
                VStack(alignment: .leading, spacing: 0) {
                    titleLine(game.away)
                    HStack(alignment: .firstTextBaseline, spacing: 24) {
                        Text(game.status == .upcoming ? "AT" : "@")
                            .font(.system(size: 40, weight: .bold))
                            .foregroundStyle(.white.opacity(0.55))
                        titleLine(game.home)
                    }
                }

                HStack(spacing: 14) {
                    Text(game.sport.rawValue)
                    dot
                    Text(game.date.formatted(.dateTime.weekday(.wide).month().day().hour().minute()))
                    if let venue = game.venue {
                        dot
                        Text(venue)
                    }
                }
                .font(.system(size: 22))
                .foregroundStyle(.white.opacity(0.85))
                .lineLimit(1)

                if game.status != .upcoming {
                    HStack(spacing: 18) {
                        scoreBlock(game.away)
                        Text(game.status == .live ? (game.period ?? "LIVE") : "FINAL")
                            .font(.system(size: 22, weight: .bold))
                            .foregroundStyle(game.status == .live ? FCTheme.gold : .white.opacity(0.7))
                        scoreBlock(game.home)
                    }
                }

                HStack(spacing: 20) {
                    if game.isWatchable {
                        Button {
                            showPlayer = true
                        } label: {
                            Label(game.status == .live ? "Watch Live" : "Watch", systemImage: "play.fill")
                                .font(.system(size: 26, weight: .bold))
                                .padding(.horizontal, 10)
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(game.status == .live ? FCTheme.live : FCTheme.gold)
                    }
                    GameLink(game: game) {
                        Text("Game Details")
                            .font(.system(size: 24, weight: .semibold))
                            .padding(.horizontal, 26)
                            .padding(.vertical, 14)
                    }
                }
                .focusSection()
                .padding(.top, 6)
            }
            .padding(.horizontal, 60)
            .padding(.bottom, 50)
        }
        .frame(height: 640)
        .fullScreenCover(isPresented: $showPlayer) {
            PlayerView(game: game)
        }
    }

    private var dot: some View {
        Circle().fill(.white.opacity(0.5)).frame(width: 5, height: 5)
    }

    private func titleLine(_ side: GameTeamSide) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 16) {
            if let rank = side.rank {
                Text("#\(rank)")
                    .font(.system(size: 42, weight: .heavy))
                    .foregroundStyle(FCTheme.gold)
            }
            Text(side.school.name.uppercased())
                .font(.system(size: 76, weight: .black))
                .kerning(2)
                .lineLimit(1)
                .minimumScaleFactor(0.55)
                .foregroundStyle(.white)
        }
    }

    private func scoreBlock(_ side: GameTeamSide) -> some View {
        HStack(spacing: 10) {
            Text(side.school.abbreviation)
                .font(.system(size: 24, weight: .bold))
                .foregroundStyle(.white.opacity(0.8))
            Text(side.score.map(String.init) ?? "–")
                .font(.system(size: 44, weight: .black, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(.white)
        }
    }
}
