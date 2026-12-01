import SwiftUI

struct GameDetailView: View {
    let game: Game
    @EnvironmentObject private var model: AppModel
    @State private var showPlayer = false

    var body: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(alignment: .leading, spacing: 40) {
                matchupHeader
                actions

                if game.status != .upcoming {
                    statsSection
                }

                infoSection
            }
            .padding(.horizontal, 80)
            .padding(.vertical, 60)
        }
        .background(
            FCTheme.heroWash(game.home.school.color).ignoresSafeArea()
        )
        .fullScreenCover(isPresented: $showPlayer) {
            PlayerView(game: game)
        }
    }

    // MARK: header

    private var matchupHeader: some View {
        VStack(alignment: .leading, spacing: 24) {
            HStack(spacing: 14) {
                if game.status == .live {
                    LiveBadge()
                } else {
                    Text(game.status == .upcoming ? "UPCOMING" : "FINAL")
                        .font(.system(size: 20, weight: .heavy))
                        .kerning(2)
                        .foregroundStyle(FCTheme.gold)
                }
                Text(game.sport.rawValue)
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.85))
            }

            HStack(spacing: 60) {
                teamColumn(game.away)
                VStack(spacing: 8) {
                    if game.status == .upcoming {
                        Text(game.date.formatted(.dateTime.weekday(.abbreviated).month().day()))
                            .font(.system(size: 26, weight: .bold))
                        Text(game.date.formatted(.dateTime.hour().minute()))
                            .font(.system(size: 36, weight: .black, design: .rounded))
                            .foregroundStyle(FCTheme.gold)
                    } else {
                        Text(game.period ?? (game.status == .live ? "LIVE" : "FINAL"))
                            .font(.system(size: 24, weight: .bold))
                            .foregroundStyle(game.status == .live ? FCTheme.gold : .white.opacity(0.7))
                    }
                }
                .frame(width: 280)
                teamColumn(game.home)
            }
            .frame(maxWidth: .infinity)

            if let venue = game.venue {
                Label(venue, systemImage: "mappin.and.ellipse")
                    .font(.system(size: 21))
                    .foregroundStyle(.white.opacity(0.8))
            }
        }
        .foregroundStyle(.white)
    }

    private func teamColumn(_ side: GameTeamSide) -> some View {
        VStack(spacing: 14) {
            SchoolBadge(school: side.school, size: 150)
            HStack(spacing: 8) {
                if let rank = side.rank {
                    Text("#\(rank)")
                        .font(.system(size: 22, weight: .bold))
                        .foregroundStyle(FCTheme.gold)
                }
                Text(side.school.name)
                    .font(.system(size: 30, weight: .heavy))
            }
            if let record = side.record {
                Text(record)
                    .font(.system(size: 20))
                    .foregroundStyle(.white.opacity(0.75))
            }
            if game.status != .upcoming {
                Text(side.score.map(String.init) ?? "–")
                    .font(.system(size: 76, weight: .black, design: .rounded))
                    .monospacedDigit()
            }
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: actions

    private var actions: some View {
        HStack(spacing: 22) {
            if game.isWatchable {
                Button {
                    showPlayer = true
                } label: {
                    Label(game.status == .live ? "Watch Live" : "Watch Replay", systemImage: "play.fill")
                        .font(.system(size: 26, weight: .bold))
                        .padding(.horizontal, 8)
                }
                .buttonStyle(.borderedProminent)
                .tint(game.status == .live ? FCTheme.live : FCTheme.gold)
            }
            if game.statsURL != nil {
                Label("Live stats via fcsports.org", systemImage: "chart.bar.fill")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(FCTheme.sky)
            }
            Spacer()
        }
        .focusSection()
    }

    // MARK: stats

    private var statsSection: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text("Team Stats")
                .font(.system(size: 32, weight: .bold))

            VStack(spacing: 0) {
                HStack {
                    Text(game.away.school.abbreviation)
                        .frame(width: 220, alignment: .leading)
                    Spacer()
                    Text(game.home.school.abbreviation)
                        .frame(width: 220, alignment: .trailing)
                }
                .font(.system(size: 21, weight: .heavy))
                .foregroundStyle(FCTheme.gold)
                .padding(.horizontal, 30)
                .padding(.vertical, 16)

                ForEach(Array(SampleData.liveStats.enumerated()), id: \.element.id) { index, line in
                    HStack {
                        Text(line.away)
                            .frame(width: 220, alignment: .leading)
                            .monospacedDigit()
                        Spacer()
                        Text(line.label)
                            .font(.system(size: 20, weight: .semibold))
                            .foregroundStyle(.white.opacity(0.75))
                        Spacer()
                        Text(line.home)
                            .frame(width: 220, alignment: .trailing)
                            .monospacedDigit()
                    }
                    .font(.system(size: 22, weight: .medium))
                    .padding(.horizontal, 30)
                    .padding(.vertical, 14)
                    .background(index.isMultiple(of: 2) ? Color.white.opacity(0.05) : .clear)
                }
            }
            .background(FCTheme.surface)
            .clipShape(RoundedRectangle(cornerRadius: 18))

            if game.statsURL != nil {
                Text("Demo box score — live numbers wire up to the PrestoSports feed for this game.")
                    .font(.system(size: 17))
                    .foregroundStyle(.white.opacity(0.6))
            }
        }
        .foregroundStyle(.white)
    }

    // MARK: info

    private var infoSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            infoRow("Sport", game.sport.rawValue)
            infoRow("Date", game.date.formatted(.dateTime.weekday(.wide).month(.wide).day().year()))
            infoRow("Time", game.date.formatted(.dateTime.hour().minute()))
            if let venue = game.venue { infoRow("Venue", venue) }
            infoRow("Conference game", game.isConference ? "Yes" : "No")
            if game.videoURL != nil { infoRow("Broadcast", "School stream (YouTube)") }
        }
        .padding(28)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(FCTheme.surface)
        .clipShape(RoundedRectangle(cornerRadius: 18))
    }

    private func infoRow(_ label: String, _ value: String) -> some View {
        HStack(alignment: .top) {
            Text(label)
                .font(.system(size: 20, weight: .semibold))
                .foregroundStyle(.white.opacity(0.65))
                .frame(width: 280, alignment: .leading)
            Text(value)
                .font(.system(size: 20, weight: .medium))
                .foregroundStyle(.white)
            Spacer(minLength: 0)
        }
    }
}
