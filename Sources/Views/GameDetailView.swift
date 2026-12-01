import SwiftUI

struct GameDetailView: View {
    let game: Game
    @EnvironmentObject private var model: AppModel
    @State private var showPlayer = false
    @State private var box: BoxScore?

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
        .task(id: game.id) {
            guard game.status != .upcoming,
                  let url = game.statsURL,
                  url.host?.contains("fcsports.org") == true,
                  url.path.contains("boxscore")
            else { return }
            box = try? await FCSportsAPI.fetchBoxScore(from: url)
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

    /// Real box score when fcsports.org has one; sample numbers in demo mode.
    private var statLines: [StatLine] {
        if let box {
            let lines = box.statLines(awayName: game.away.school.name,
                                      homeName: game.home.school.name)
            if !lines.isEmpty { return lines }
        }
        return model.usingLiveData ? [] : SampleData.liveStats
    }

    @ViewBuilder
    private var statsSection: some View {
        VStack(alignment: .leading, spacing: 20) {
            if let box, !box.lineRows.isEmpty {
                lineScoreCard(box)
            }

            let lines = statLines
            if !lines.isEmpty {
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

                    ForEach(Array(lines.enumerated()), id: \.element.id) { index, line in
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

                if box == nil && !model.usingLiveData {
                    Text("Demo box score — live numbers load from fcsports.org for real games.")
                        .font(.system(size: 17))
                        .foregroundStyle(.white.opacity(0.6))
                }
            }

            if let box { leadersRow(box) }
        }
        .foregroundStyle(.white)
    }

    private func lineScoreCard(_ box: BoxScore) -> some View {
        VStack(alignment: .leading, spacing: 20) {
            Text("Score by Period")
                .font(.system(size: 32, weight: .bold))

            VStack(spacing: 0) {
                HStack(spacing: 0) {
                    Text("")
                        .frame(width: 320, alignment: .leading)
                    ForEach(box.periodHeaders, id: \.self) { h in
                        Text(h)
                            .frame(width: 90, alignment: .trailing)
                    }
                    Text("T")
                        .frame(width: 110, alignment: .trailing)
                    Spacer(minLength: 0)
                }
                .font(.system(size: 20, weight: .heavy))
                .foregroundStyle(FCTheme.gold)
                .padding(.horizontal, 30)
                .padding(.vertical, 14)

                ForEach(Array(box.lineRows.enumerated()), id: \.element) { index, row in
                    HStack(spacing: 0) {
                        Text(row.name)
                            .font(.system(size: 22, weight: .semibold))
                            .lineLimit(1)
                            .frame(width: 320, alignment: .leading)
                        ForEach(Array(row.periods.enumerated()), id: \.offset) { _, p in
                            Text(p)
                                .frame(width: 90, alignment: .trailing)
                        }
                        Text(row.total)
                            .fontWeight(.black)
                            .frame(width: 110, alignment: .trailing)
                        Spacer(minLength: 0)
                    }
                    .font(.system(size: 22, weight: .medium))
                    .monospacedDigit()
                    .padding(.horizontal, 30)
                    .padding(.vertical, 14)
                    .background(index.isMultiple(of: 2) ? Color.white.opacity(0.05) : .clear)
                }
            }
            .background(FCTheme.surface)
            .clipShape(RoundedRectangle(cornerRadius: 18))
        }
    }

    @ViewBuilder
    private func leadersRow(_ box: BoxScore) -> some View {
        let pairs: [(School, String)] = [game.away.school, game.home.school].compactMap { school in
            box.team(matching: school.name)?.topScorer.map { (school, $0) }
        }
        if !pairs.isEmpty {
            HStack(spacing: 24) {
                ForEach(pairs.indices, id: \.self) { i in
                    let (school, leader) = pairs[i]
                    HStack(spacing: 14) {
                        SchoolBadge(school: school, size: 52)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Top scorer")
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundStyle(FCTheme.textSecondary)
                            Text(leader)
                                .font(.system(size: 20, weight: .bold))
                        }
                    }
                    .padding(.horizontal, 22)
                    .padding(.vertical, 14)
                    .background(FCTheme.surface)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                }
                Spacer(minLength: 0)
            }
        }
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
