import SwiftUI

/// A game page. Doubleheader nights (women's and men's basketball, same
/// gym, back to back) get a segmented switch at the top; switching swaps
/// the whole page to the other game.
struct GameScreen: View {
    let game: Game
    @EnvironmentObject private var model: AppModel
    @State private var picked: Game?

    var body: some View {
        let active = model.current(picked ?? game)
        GamePage(game: active, doubleheader: model.doubleheader(for: active)) { picked = $0 }
            .id(active.id)
    }
}

struct GamePage: View {
    let game: Game
    let doubleheader: [Game]?
    var onPick: (Game) -> Void

    @EnvironmentObject private var model: AppModel
    @State private var playing = false
    @State private var box: BoxScore?
    @State private var live: LiveGameStats?

    private static let livePollSeconds: Double = 20

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                if game.isWatchable {
                    videoArea
                }
                if let doubleheader {
                    doubleheaderPicker(doubleheader)
                }
                if game.isMeet {
                    meetHeader
                } else {
                    scoreHeader
                    if game.isWatchable {
                        AirPlayHint(text: "AirPlay this game to your TV and follow the stats here.")
                    }
                    stats
                }
                info
            }
            .padding()
        }
        .homestandCanvas()
        .navigationTitle(game.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                AirPlayButton().frame(width: 30, height: 30)
            }
        }
        .task(id: game.id) { await loadBoxScore() }
        .task(id: game.id) { await pollLiveStats() }
    }

    // MARK: video

    private var videoArea: some View {
        ZStack {
            if playing {
                WatchView(game: game)
            } else {
                FCTheme.heroWash(game.home.school.color)
                VStack(spacing: 14) {
                    HStack(spacing: 18) {
                        SchoolBadge(school: game.away.school, size: 48)
                        Text("at").font(.headline).foregroundStyle(.white.opacity(0.6))
                        SchoolBadge(school: game.home.school, size: 48)
                    }
                    Button {
                        playing = true
                    } label: {
                        Label(game.status == .live ? "Watch Live" : "Watch", systemImage: "play.fill")
                            .font(.headline)
                            .foregroundStyle(.black)
                            .padding(.horizontal, 22)
                            .padding(.vertical, 11)
                            .background(FCTheme.gold, in: Capsule())
                    }
                }
            }
        }
        .aspectRatio(16 / 9, contentMode: .fit)
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    // MARK: doubleheader

    private func doubleheaderPicker(_ games: [Game]) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("DOUBLEHEADER", systemImage: "rectangle.split.2x1.fill")
                .font(.system(size: 12, weight: .heavy))
                .kerning(1.2)
                .foregroundStyle(FCTheme.gold)
            Picker("Doubleheader", selection: Binding(
                get: { game.id },
                set: { id in
                    if id != game.id, let g = games.first(where: { $0.id == id }) { onPick(g) }
                }
            )) {
                ForEach(games) { g in
                    Text(model.current(g).doubleheaderLabel).tag(g.id)
                }
            }
            .pickerStyle(.segmented)
        }
    }

    // MARK: score header

    private var awayScore: Int? { liveStarted?.away.score ?? game.away.score }
    private var homeScore: Int? { liveStarted?.home.score ?? game.home.score }

    private var scoreHeader: some View {
        VStack(spacing: 12) {
            HStack(spacing: 6) {
                if isLive { LiveTag() }
                Text(game.postseason ?? game.sport.rawValue)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(FCTheme.textSecondary)
            }
            HStack {
                teamColumn(game.away)
                Spacer()
                VStack(spacing: 4) {
                    if game.showsScores {
                        Text("\(awayScore ?? 0) – \(homeScore ?? 0)")
                            .font(.system(size: 38, weight: .heavy).monospacedDigit())
                    } else {
                        Text(game.date.formatted(date: .omitted, time: .shortened))
                            .font(.title2.weight(.bold))
                    }
                    Text(statusText)
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(isLive ? FCTheme.gold : FCTheme.textSecondary)
                }
                Spacer()
                teamColumn(game.home)
            }
        }
        .padding(16)
        .background(FCTheme.surface, in: RoundedRectangle(cornerRadius: 16))
    }

    private var isLive: Bool { liveStarted?.isLive ?? (game.status == .live) }

    private var statusText: String {
        if let liveStarted { return liveStarted.statusText }
        if game.status == .upcoming {
            return game.date.formatted(.dateTime.weekday(.wide).month().day())
        }
        return game.statusLine
    }

    private func teamColumn(_ side: GameTeamSide) -> some View {
        VStack(spacing: 6) {
            SchoolBadge(school: side.school, size: 54)
            Text(side.school.name)
                .font(.caption.weight(.bold))
                .multilineTextAlignment(.center)
                .lineLimit(2)
            if let record = side.record {
                Text(record).font(.caption2).foregroundStyle(FCTheme.textSecondary)
            }
        }
        .frame(width: 96)
    }

    // MARK: stats

    private var liveStarted: LiveGameStats? {
        guard let live, live.hasStarted else { return nil }
        return live
    }

    /// Live SIDEARM totals first, then the conference site box score, then
    /// sample numbers in demo mode (same order as Apple TV).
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
        return !Edition.sampleGames || model.usingLiveData || game.status == .upcoming ? [] : SampleData.liveStats
    }

    @ViewBuilder
    private var stats: some View {
        if let liveStarted {
            lineScore(liveStarted.boxScore(awayName: game.away.school.name,
                                           homeName: game.home.school.name))
        } else if let box, !box.lineRows.isEmpty {
            lineScore(box)
        }
        let lines = statLines
        if !lines.isEmpty {
            teamStats(lines)
        }
        if let liveStarted {
            leaders(liveStarted)
            if !liveStarted.recentPlays.isEmpty {
                recentPlays(liveStarted)
            }
        }
    }

    private func lineScore(_ b: BoxScore) -> some View {
        Panel("Score by Period") {
            Grid(alignment: .trailing, horizontalSpacing: 14, verticalSpacing: 8) {
                GridRow {
                    Text("").gridColumnAlignment(.leading)
                    ForEach(Array(b.periodHeaders.enumerated()), id: \.offset) { _, h in Text(h) }
                    Text("T")
                }
                .font(.caption.weight(.semibold))
                .foregroundStyle(FCTheme.textSecondary)
                ForEach(Array(b.lineRows.enumerated()), id: \.offset) { _, row in
                    GridRow {
                        Text(row.name).lineLimit(1).gridColumnAlignment(.leading)
                        ForEach(Array(row.periods.enumerated()), id: \.offset) { _, p in Text(p) }
                        Text(row.total).fontWeight(.bold)
                    }
                }
            }
            .font(.subheadline.monospacedDigit())
        }
    }

    private func teamStats(_ lines: [StatLine]) -> some View {
        Panel("Team Stats") {
            HStack {
                Text(game.away.school.abbreviation)
                Spacer()
                Text(game.home.school.abbreviation)
            }
            .font(.caption.weight(.bold))
            .foregroundStyle(FCTheme.textSecondary)
            ForEach(lines) { line in
                HStack {
                    Text(line.away).frame(width: 70, alignment: .leading)
                    Spacer()
                    Text(line.label)
                        .font(.footnote)
                        .foregroundStyle(FCTheme.textSecondary)
                        .multilineTextAlignment(.center)
                    Spacer()
                    Text(line.home).frame(width: 70, alignment: .trailing)
                }
                .font(.subheadline.weight(.semibold).monospacedDigit())
            }
        }
    }

    private func leaders(_ s: LiveGameStats) -> some View {
        Panel("Leaders") {
            HStack(alignment: .top, spacing: 16) {
                leaderColumn(game.away.school, s.away.leaders)
                leaderColumn(game.home.school, s.home.leaders)
            }
        }
    }

    private func leaderColumn(_ school: School, _ leaders: [LiveGameStats.Leader]) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(school.abbreviation)
                .font(.caption.weight(.bold))
                .foregroundStyle(FCTheme.textSecondary)
            ForEach(Array(leaders.prefix(3).enumerated()), id: \.offset) { _, l in
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(l.value) \(l.category.lowercased())")
                        .font(.subheadline.weight(.bold).monospacedDigit())
                    Text(l.player)
                        .font(.caption)
                        .foregroundStyle(FCTheme.textSecondary)
                        .lineLimit(1)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func recentPlays(_ s: LiveGameStats) -> some View {
        Panel("Recent Plays") {
            ForEach(Array(s.recentPlays.prefix(6).enumerated()), id: \.offset) { _, play in
                HStack(alignment: .top, spacing: 10) {
                    Text(play.time)
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(FCTheme.textSecondary)
                        .frame(width: 74, alignment: .leading)
                    Text(play.narrative)
                        .font(.footnote)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    if let score = play.score {
                        Text(score).font(.caption.weight(.bold).monospacedDigit())
                    }
                }
            }
        }
    }

    // MARK: meet

    /// A meet page: the event, then each conference team's finish. Full
    /// individual results live on the timing company's page (Game Info).
    @ViewBuilder
    private var meetHeader: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(game.postseason ?? game.sport.rawValue)
                .font(.caption.weight(.semibold))
                .foregroundStyle(FCTheme.textSecondary)
            Text(game.meet ?? "")
                .font(.title2.weight(.heavy))
            Text(game.status == .finished
                 ? "Final · " + game.date.formatted(.dateTime.weekday(.wide).month(.abbreviated).day())
                 : game.allDay ? game.date.formatted(.dateTime.weekday(.wide).month(.abbreviated).day())
                 : game.date.formatted(date: .complete, time: .shortened))
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(FCTheme.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(FCTheme.surface, in: RoundedRectangle(cornerRadius: 16))

        Panel(game.status == .finished ? "Team Finishes" : "Conference Teams Entered") {
            ForEach(game.entries, id: \.school.id) { entry in
                HStack(spacing: 10) {
                    SchoolBadge(school: entry.school, size: 30)
                    Text(entry.school.name).font(.subheadline.weight(.semibold))
                    Spacer()
                    Text(entry.result ?? "—")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(entry.result == nil ? FCTheme.textSecondary : .white)
                }
            }
        }
    }

    // MARK: info

    private var info: some View {
        Panel("Game Info") {
            infoRow("Date", game.allDay
                    ? game.date.formatted(date: .complete, time: .omitted)
                    : game.date.formatted(date: .complete, time: .shortened))
            if let venue = game.venue { infoRow("Venue", venue) }
            infoRow("Sport", game.sport.rawValue)
            if let postseason = game.postseason { infoRow("Event", postseason) }
            if !game.isMeet {
                infoRow("Type", game.isExhibition ? "Exhibition" : (game.isConference ? "Conference" : "Non-conference"))
            }
            if let stats = game.liveStatsURL ?? game.statsURL {
                Link(destination: stats) {
                    Label(game.isMeet ? "Full results" : "Full stats", systemImage: "chart.bar.doc.horizontal")
                        .font(.subheadline.weight(.semibold))
                }
            }
        }
    }

    private func infoRow(_ label: String, _ value: String) -> some View {
        HStack(alignment: .top) {
            Text(label)
                .foregroundStyle(FCTheme.textSecondary)
                .frame(width: 70, alignment: .leading)
            Text(value)
            Spacer(minLength: 0)
        }
        .font(.subheadline)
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

    /// Reads SIDEARM Stats now, then every 20 s while the game is on.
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
}
