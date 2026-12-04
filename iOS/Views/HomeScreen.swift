import SwiftUI

/// Home: the spotlight game, then rows (Live Now, playoffs, Upcoming,
/// Replays) and top stories — the Apple TV home, laid out for a phone.
struct HomeScreen: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var favorites: FavoritesStore
    @Environment(\.switchConference) private var switchConference

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 26) {
                if model.games.isEmpty {
                    LoadStatus(empty: "No games scheduled right now.")
                        .padding(.horizontal)
                }
                if let hero = model.featured(favorites: favorites.schoolIDs) {
                    NavigationLink(value: hero) {
                        HeroCard(game: model.current(hero))
                    }
                    .buttonStyle(.plain)
                    .padding(.horizontal)
                }

                Button(action: switchConference) {
                    Text(model.conference.name.uppercased())
                        .font(.caption.weight(.black))
                        .kerning(1.2)
                        .foregroundStyle(FCTheme.textSecondary)
                }
                .disabled(!Edition.picksConference)
                .padding(.horizontal)

                AirPlayHint().padding(.horizontal)

                row("Live Now", Spotlight.ranked(model.liveGames, favorites: favorites.schoolIDs))
                ForEach(model.postseasonEvents) { event in
                    row(event.name, event.games)
                }
                row("Upcoming", Array(favorites.prioritized(model.upcoming).prefix(12)))
                row("Replays", Array(model.replays.prefix(12)))
                stories
            }
            .padding(.vertical)
        }
        .homestandCanvas()
        .refreshable { await model.refresh() }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                if Edition.picksConference {
                    Button(action: switchConference) {
                        HStack(spacing: 2) {
                            ConferenceBadge(conference: model.conference, size: 30)
                            Image(systemName: "chevron.down")
                                .font(.caption.weight(.bold))
                                .foregroundStyle(FCTheme.textSecondary)
                        }
                    }
                    .accessibilityLabel("Switch conference, now \(model.conference.shortName)")
                } else {
                    ConferenceBadge(conference: model.conference, size: 30)
                        .accessibilityLabel(model.conference.name)
                }
            }
            ToolbarItem(placement: .principal) { BrandLockup(height: 28) }
            ToolbarItem(placement: .topBarTrailing) {
                AirPlayButton().frame(width: 30, height: 30)
            }
        }
    }

    @ViewBuilder
    private func row(_ title: String, _ games: [Game]) -> some View {
        if !games.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                Text(title)
                    .font(.title3.weight(.bold))
                    .padding(.horizontal)
                ScrollView(.horizontal, showsIndicators: false) {
                    LazyHStack(spacing: 12) {
                        ForEach(games) { game in
                            NavigationLink(value: game) {
                                GameCard(game: model.current(game))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal)
                }
            }
        }
    }

    @ViewBuilder
    private var stories: some View {
        if !model.news.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                Text("Top Stories")
                    .font(.title3.weight(.bold))
                ForEach(model.news.prefix(5)) { item in
                    NavigationLink(value: item) {
                        StoryRow(item: item)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal)
        }
    }
}

/// The big card at the top of Home.
struct HeroCard: View {
    let game: Game

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 8) {
                if game.status == .live { LiveTag() }
                Text((game.postseason ?? game.sport.rawValue).uppercased())
                    .font(.caption.weight(.heavy))
                    .kerning(1)
                    .foregroundStyle(.white.opacity(0.8))
                    .lineLimit(1)
            }

            if game.isMeet {
                MeetLines(game: game, max: 3, badge: 32)
                Text(game.statusLine)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(game.status == .live ? FCTheme.gold : .white.opacity(0.75))
            } else {
            HStack(alignment: .center) {
                side(game.away)
                Spacer()
                VStack(spacing: 4) {
                    if game.showsScores {
                        Text("\(game.away.score ?? 0) – \(game.home.score ?? 0)")
                            .font(.system(size: 34, weight: .heavy).monospacedDigit())
                    } else {
                        Text("at").font(.title3.weight(.bold)).foregroundStyle(.white.opacity(0.6))
                    }
                    Text(game.statusLine)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(game.status == .live ? FCTheme.gold : .white.opacity(0.75))
                }
                Spacer()
                side(game.home)
            }
            }

            if game.isWatchable {
                NavigationLink(value: PlayGame(game: game)) {
                    Label(game.status == .live ? "Watch Live" : "Watch", systemImage: "play.fill")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(.black)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 9)
                        .background(FCTheme.gold, in: Capsule())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(FCTheme.heroWash(game.home.school.color), in: RoundedRectangle(cornerRadius: 22))
        .overlay(RoundedRectangle(cornerRadius: 22).strokeBorder(.white.opacity(0.1)))
    }

    private func side(_ s: GameTeamSide) -> some View {
        VStack(spacing: 6) {
            SchoolBadge(school: s.school, size: 58)
            Text(s.school.abbreviation)
                .font(.caption.weight(.bold))
            if let record = s.record {
                Text(record).font(.caption2).foregroundStyle(.white.opacity(0.7))
            }
        }
        .frame(width: 80)
    }
}
