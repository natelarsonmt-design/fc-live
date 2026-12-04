import SwiftUI

/// A game page. For a doubleheader (women's and men's basketball back to
/// back in the same gym) a toggle at the top switches between the two games.
struct GameDetailView: View {
    let game: Game
    @EnvironmentObject private var model: AppModel
    @State private var picked: Game?

    var body: some View {
        let active = picked ?? game
        GameDetailPage(game: active,
                       doubleheader: model.doubleheader(for: active),
                       onPick: { picked = $0 })
            // A fresh page per game, so stats and polling restart cleanly.
            .id(active.id)
    }
}

struct GameDetailPage: View {
    let game: Game
    var doubleheader: [Game]? = nil
    var onPick: (Game) -> Void = { _ in }
    @EnvironmentObject private var model: AppModel
    @State private var showPlayer = false
    @State private var box: BoxScore?
    @State private var live: LiveGameStats?

    /// How often an open, in-progress game re-reads SIDEARM Stats.
    private static let livePollSeconds: Double = 20

    /// The game as shown: latest schedule copy, with live score + clock on top.
    private var shown: Game {
        let latest = model.current(game)
        return live?.apply(to: latest) ?? latest
    }

    private var liveStarted: LiveGameStats? {
        guard let live, live.hasStarted else { return nil }
        return live
    }

    var body: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(alignment: .leading, spacing: 40) {
                if let doubleheader {
                    DoubleheaderToggle(games: doubleheader.map { model.current($0) },
                                       selectedID: game.id,
                                       onPick: onPick)
                }
                matchupHeader
                actions

                if shown.status != .upcoming || liveStarted != nil {
                    statsSection
                }

                infoSection
                    .scrollStop()
            }
            .padding(.horizontal, 80)
            .padding(.vertical, 60)
        }
        .background(
            FCTheme.heroWash(game.home.school.color).ignoresSafeArea()
        )
        .fullScreenCover(isPresented: $showPlayer) {
            PlayerView(game: shown)
        }
        .task(id: game.id) {
            await loadBoxScore()
        }
        .task(id: game.id) {
            await pollLiveStats()
        }
    }

    // MARK: loading

    private func loadBoxScore() async {
        guard game.status == .finished,
              let url = game.statsURL,
              Conferences.isConferenceSite(url),
              url.path.contains("boxscore")
        else { return }
        box = try? await FCSportsAPI.fetchBoxScore(from: url)
    }

    /// Reads SIDEARM Stats now, then every 20s while the game is in progress.
    private func pollLiveStats() async {
        guard game.hasLiveStats, model.current(game).status != .upcoming else { return }
        while !Task.isCancelled {
            if let stats = await SidearmLiveStats.fetch(for: game) {
                live = stats
            }
            let keepPolling = live?.isLive ?? (model.current(game).status == .live)
            guard keepPolling else { return }
            try? await Task.sleep(for: .seconds(Self.livePollSeconds))
        }
    }

    // MARK: header

    private var matchupHeader: some View {
        let g = shown
        return VStack(alignment: .leading, spacing: 24) {
            HStack(spacing: 14) {
                if g.status == .live {
                    LiveBadge()
                } else {
                    Text(g.status == .upcoming ? "UPCOMING" : "FINAL")
                        .font(.system(size: 20, weight: .heavy))
                        .kerning(2)
                        .foregroundStyle(FCTheme.gold)
                }
                Text(g.sport.rawValue)
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.85))
            }

            HStack(spacing: 60) {
                teamColumn(g.away, status: g.status)
                VStack(spacing: 8) {
                    if g.status == .upcoming {
                        Text(g.date.formatted(.dateTime.weekday(.abbreviated).month().day()))
                            .font(.system(size: 26, weight: .bold))
                        Text(g.date.formatted(.dateTime.hour().minute()))
                            .font(.system(size: 36, weight: .black, design: .rounded))
                            .foregroundStyle(FCTheme.gold)
                    } else {
                        Text(g.period ?? (g.status == .live ? "LIVE" : "FINAL"))
                            .font(.system(size: 24, weight: .bold))
                            .multilineTextAlignment(.center)
                            .foregroundStyle(g.status == .live ? FCTheme.gold : .white.opacity(0.7))
                            .contentTransition(.numericText())
                        if live?.isLive == true {
                            Text("Updating live")
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundStyle(.white.opacity(0.55))
                        }
                    }
                }
                .frame(width: 280)
                teamColumn(g.home, status: g.status)
            }
            .frame(maxWidth: .infinity)

            if let venue = g.venue {
                Label(venue, systemImage: "mappin.and.ellipse")
                    .font(.system(size: 21))
                    .foregroundStyle(.white.opacity(0.8))
            }
        }
        .foregroundStyle(.white)
        .animation(.easeInOut(duration: 0.3), value: g.period)
    }

    private func teamColumn(_ side: GameTeamSide, status: GameStatus) -> some View {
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
            if status != .upcoming {
                Text(side.score.map(String.init) ?? "–")
                    .font(.system(size: 76, weight: .black, design: .rounded))
                    .monospacedDigit()
                    .contentTransition(.numericText())
            }
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: actions

    private var actions: some View {
        let g = shown
        return HStack(spacing: 22) {
            if g.isWatchable {
                Button {
                    showPlayer = true
                } label: {
                    Label(g.status == .live ? "Watch Live" : "Watch Replay", systemImage: "play.fill")
                        .font(.system(size: 26, weight: .bold))
                        .padding(.horizontal, 8)
                }
                .buttonStyle(.borderedProminent)
                .tint(g.status == .live ? FCTheme.live : FCTheme.gold)
            }
            if liveStarted != nil {
                Label(g.status == .live ? "Live stats" : "Stats", systemImage: "chart.bar.fill")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(FCTheme.sky)
            } else if g.statsURL != nil {
                Label("Stats via fcsports.org", systemImage: "chart.bar.fill")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(FCTheme.sky)
            }
            Spacer()
        }
        .focusSection()
    }

    // MARK: stats

    /// Live SIDEARM totals first, then the fcsports.org box score, then
    /// sample numbers in demo mode.
    private var statLines: [StatLine] {
        if let liveStarted {
            let lines = liveStarted.statLines
            if !lines.isEmpty { return lines }
        }
        if let box {
            let lines = box.statLines(awayName: game.away.school.name,
                                      homeName: game.home.school.name)
            if !lines.isEmpty { return lines }
        }
        return !Edition.sampleGames || model.usingLiveData ? [] : SampleData.liveStats
    }

    @ViewBuilder
    private var statsSection: some View {
        VStack(alignment: .leading, spacing: 40) {
            if let liveStarted {
                lineScoreCard(liveStarted.boxScore(awayName: game.away.school.name,
                                                   homeName: game.home.school.name))
                    .scrollStop()
            } else if let box, !box.lineRows.isEmpty {
                lineScoreCard(box)
                    .scrollStop()
            }

            if let liveStarted, !liveStarted.recentPlays.isEmpty {
                recentPlaysCard(liveStarted)
                    .scrollStop()
            }

            let lines = statLines
            if !lines.isEmpty {
                teamStatsCard(lines)
                    .scrollStop()
            }

            if let liveStarted {
                if !(liveStarted.away.leaders.isEmpty && liveStarted.home.leaders.isEmpty) {
                    liveLeadersCard(liveStarted)
                        .scrollStop()
                }
            } else if let box {
                leadersRow(box)
            }
        }
        .foregroundStyle(.white)
    }

    private func teamStatsCard(_ lines: [StatLine]) -> some View {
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

            if box == nil && liveStarted == nil && !model.usingLiveData {
                Text("Demo box score — live numbers load from fcsports.org for real games.")
                    .font(.system(size: 17))
                    .foregroundStyle(.white.opacity(0.6))
            }
        }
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

    // MARK: live leaders + plays

    private func liveLeadersCard(_ stats: LiveGameStats) -> some View {
        VStack(alignment: .leading, spacing: 20) {
            Text("Game Leaders")
                .font(.system(size: 32, weight: .bold))

            HStack(alignment: .top, spacing: 24) {
                leaderColumn(school: game.away.school, leaders: stats.away.leaders)
                leaderColumn(school: game.home.school, leaders: stats.home.leaders)
            }
        }
    }

    private func leaderColumn(school: School, leaders: [LiveGameStats.Leader]) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 14) {
                SchoolBadge(school: school, size: 48)
                Text(school.name)
                    .font(.system(size: 22, weight: .heavy))
            }
            ForEach(leaders.prefix(3), id: \.self) { leader in
                HStack(spacing: 16) {
                    Text(Self.shortCategory(leader.category))
                        .font(.system(size: 16, weight: .heavy))
                        .kerning(1)
                        .foregroundStyle(FCTheme.gold)
                        .frame(width: 56, alignment: .leading)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(leader.player)
                            .font(.system(size: 21, weight: .bold))
                            .lineLimit(1)
                        if let n = leader.number, !n.isEmpty {
                            Text("#\(n)")
                                .font(.system(size: 16))
                                .foregroundStyle(FCTheme.textSecondary)
                        }
                    }
                    Spacer(minLength: 8)
                    Text(leader.value)
                        .font(.system(size: 30, weight: .black, design: .rounded))
                        .monospacedDigit()
                }
            }
            if leaders.isEmpty {
                Text("No leaders yet")
                    .font(.system(size: 18))
                    .foregroundStyle(FCTheme.textSecondary)
            }
        }
        .padding(26)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(FCTheme.surface)
        .clipShape(RoundedRectangle(cornerRadius: 18))
    }

    static func shortCategory(_ category: String) -> String {
        switch category {
        case "Points": return "PTS"
        case "Rebounds": return "REB"
        case "Assists": return "AST"
        case "Steals": return "STL"
        case "Blocks": return "BLK"
        case "Passing": return "PASS"
        case "Rushing": return "RUSH"
        case "Receiving": return "REC"
        default: return String(category.prefix(4)).uppercased()
        }
    }

    private func recentPlaysCard(_ stats: LiveGameStats) -> some View {
        VStack(alignment: .leading, spacing: 20) {
            Text(stats.isLive ? "Latest Plays" : "Final Plays")
                .font(.system(size: 32, weight: .bold))

            VStack(spacing: 0) {
                ForEach(Array(stats.recentPlays.prefix(5).enumerated()), id: \.offset) { index, play in
                    HStack(spacing: 20) {
                        Circle()
                            .fill(play.isHome.map { $0 ? game.home.school.color : game.away.school.color }
                                  ?? Color.white.opacity(0.3))
                            .frame(width: 14, height: 14)
                        Text(play.time)
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundStyle(FCTheme.textSecondary)
                            .monospacedDigit()
                            .frame(width: 170, alignment: .leading)
                        Text(play.narrative)
                            .font(.system(size: 21, weight: .medium))
                            .lineLimit(2)
                        Spacer(minLength: 12)
                        if let score = play.score {
                            Text(score)
                                .font(.system(size: 21, weight: .bold))
                                .monospacedDigit()
                        }
                    }
                    .padding(.horizontal, 30)
                    .padding(.vertical, 16)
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
            .scrollStop()
        }
    }

    // MARK: info

    private var infoSection: some View {
        let g = shown
        return VStack(alignment: .leading, spacing: 14) {
            infoRow("Sport", g.sport.rawValue)
            infoRow("Date", g.date.formatted(.dateTime.weekday(.wide).month(.wide).day().year()))
            infoRow("Time", g.date.formatted(.dateTime.hour().minute()))
            if let venue = g.venue { infoRow("Venue", venue) }
            infoRow("Conference game", g.isConference ? "Yes" : "No")
            if g.videoURL != nil { infoRow("Broadcast", "School stream (YouTube)") }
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

// MARK: - Scroll stops

/// tvOS only scrolls to things that can take focus, so each stats card is a
/// focus stop: swiping down on the remote walks the page card by card, with
/// a soft outline on the card in view.
private struct ScrollStop: ViewModifier {
    @FocusState private var focused: Bool

    func body(content: Content) -> some View {
        content
            .padding(focused ? 12 : 0)
            .background(
                RoundedRectangle(cornerRadius: 24)
                    .stroke(Color.white.opacity(focused ? 0.45 : 0), lineWidth: 3)
            )
            .padding(focused ? -12 : 0)
            .focusable()
            .focused($focused)
            .animation(.easeOut(duration: 0.15), value: focused)
    }
}

private extension View {
    func scrollStop() -> some View { modifier(ScrollStop()) }
}

// MARK: - Doubleheader toggle

/// "Women's · Final | Men's · 2nd Half" pills at the top of a game page.
struct DoubleheaderToggle: View {
    let games: [Game]
    let selectedID: String
    var onPick: (Game) -> Void

    var body: some View {
        HStack(spacing: 18) {
            Label("DOUBLEHEADER", systemImage: "rectangle.split.2x1.fill")
                .font(.system(size: 18, weight: .heavy))
                .kerning(1.5)
                .foregroundStyle(FCTheme.gold)
                .padding(.trailing, 6)
            ForEach(games) { g in
                Button {
                    if g.id != selectedID { onPick(g) }
                } label: {
                    HStack(spacing: 10) {
                        if g.status == .live {
                            Circle().fill(FCTheme.live).frame(width: 10, height: 10)
                        }
                        Text(Self.label(for: g))
                    }
                }
                .buttonStyle(PillTabStyle(selected: g.id == selectedID))
            }
            Spacer(minLength: 0)
        }
        .focusSection()
    }

    static func label(for g: Game) -> String {
        let who = g.sport == .womensBasketball ? "Women's" : "Men's"
        switch g.status {
        case .live: return "\(who) · \(g.period ?? "Live")"
        case .finished: return "\(who) · Final"
        case .upcoming: return "\(who) · \(g.date.formatted(date: .omitted, time: .shortened))"
        }
    }
}
