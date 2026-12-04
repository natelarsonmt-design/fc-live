import SwiftUI

/// A game page. Doubleheader nights (women's and men's basketball, same
/// gym, back to back) get a segmented switch at the top; switching swaps
/// the whole page to the other game.
struct GameScreen: View {
    let game: Game
    /// Start the video as the page opens (the Watch button on Home).
    var autoPlay = false
    @EnvironmentObject private var model: AppModel
    @State private var picked: Game?

    var body: some View {
        let active = model.current(picked ?? game)
        GamePage(game: active, doubleheader: model.doubleheader(for: active),
                 autoPlay: autoPlay && active.id == game.id) { picked = $0 }
            .id(active.id)
    }
}

/// Home's Watch button: open the game and play it.
struct PlayGame: Hashable {
    let game: Game
}

struct GamePage: View {
    let game: Game
    let doubleheader: [Game]?
    var autoPlay = false
    var onPick: (Game) -> Void

    @EnvironmentObject private var model: AppModel
    @State private var playing = false
    @State private var foundVideo: String?
    @State private var looked = false
    @State private var startAt: Int?
    @State private var webPage: WebPage?
    @State private var box: BoxScore?
    @State private var live: LiveGameStats?
    @State private var showPlayers = false
    @State private var playerSide = 0
    @State private var playerGroup: String?

    private static let livePollSeconds: Double = 20

    @Environment(\.verticalSizeClass) private var heightClass

    /// An iPhone turned sideways while the video plays: the video fills the
    /// screen. The player keeps its place in the view tree, so it plays on.
    private var full: Bool { playing && heightClass == .compact }

    var body: some View {
        GeometryReader { screen in
            ScrollViewReader { scroller in
                ScrollView {
                    VStack(spacing: 16) {
                        if game.isWatchable {
                            videoArea
                                .frame(width: full ? screen.size.width : nil,
                                       height: full ? screen.size.height : nil)
                                .background(full ? Color.black : Color.clear)
                                .id("video")
                        }
                        if !full {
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
                    }
                    .padding(full ? 0 : 16)
                }
                .scrollDisabled(full)
                .onChange(of: full) {
                    if full { scroller.scrollTo("video", anchor: .top) }
                }
            }
        }
        .ignoresSafeArea(.all, edges: full ? .all : [])
        .homestandCanvas()
        .navigationTitle(game.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(full ? .hidden : .automatic, for: .navigationBar, .tabBar)
        .statusBarHidden(full)
        .persistentSystemOverlays(full ? .hidden : .automatic)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                AirPlayButton().frame(width: 30, height: 30)
            }
        }
        .task(id: game.id) { await loadBoxScore() }
        .task(id: "\(game.id)-\(game.status)") { await findBroadcast() }
        .task(id: game.id) { if autoPlay { watch() } }
        .fullScreenCover(item: $webPage) { page in
            SafariView(url: page.url).ignoresSafeArea()
        }
        .task(id: game.id) { await pollLiveStats() }
    }

    // MARK: video

    /// A channel link's broadcast of this game, found before Watch is tapped,
    /// and where in it a doubleheader's second game begins.
    private func findBroadcast() async {
        guard game.hlsURL == nil else {
            looked = true
            return
        }
        var id = YouTubeEmbed.videoID(from: game.videoURL)
        if id == nil, YouTubeLookup.channelURL(game.videoURL) != nil {
            id = await YouTubeLookup.find(for: game)
            foundVideo = id
        }
        if let id { startAt = await YouTubeLookup.startOffset(videoID: id, for: game) }
        looked = true
    }

    private func watch() {
        if WatchView.playsInline(game) {
            playing = true
        } else if let url = game.videoURL {
            webPage = WebPage(url: url)
        }
    }

    private var videoArea: some View {
        ZStack {
            if playing {
                WatchView(game: game, foundVideoID: foundVideo, looked: looked, startAt: startAt)
            } else {
                FCTheme.heroWash(game.home.school.color)
                VStack(spacing: 14) {
                    HStack(spacing: 18) {
                        SchoolBadge(school: game.away.school, size: 48)
                        Text("at").font(.headline).foregroundStyle(.white.opacity(0.6))
                        SchoolBadge(school: game.home.school, size: 48)
                    }
                    Button {
                        watch()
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
        .clipShape(RoundedRectangle(cornerRadius: full ? 0 : 16))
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
        if let teams = playerTeams {
            statsPanel(lines, teams)
        } else if !lines.isEmpty {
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

    /// Player lines for both teams: live stats, else the box score page.
    private var playerTeams: [BoxScore.TeamTotals]? {
        let away = game.away.school.name, home = game.home.school.name
        if let liveStarted {
            let teams = liveStarted.boxScore(awayName: away, homeName: home).teams
            if teams.count == 2 { return teams }
        }
        guard let pair = box?.pair(awayName: away, homeName: home),
              !(pair.away.playerGroups.isEmpty && pair.home.playerGroups.isEmpty)
        else { return nil }
        return [pair.away, pair.home]
    }

    /// Team totals side by side, and each player's line, one team at a time.
    private func statsPanel(_ lines: [StatLine], _ teams: [BoxScore.TeamTotals]) -> some View {
        let players = showPlayers || lines.isEmpty
        let side = min(max(playerSide, 0), 1)
        // Sports with several player tables (football, baseball, soccer):
        // pick one; both teams share the choice.
        var titles: [String] = []
        for t in teams { for g in t.playerGroups where !titles.contains(g.title) { titles.append(g.title) } }
        let title = playerGroup.flatMap { titles.contains($0) ? $0 : nil } ?? titles.first
        let group = teams[side].playerGroups.first { $0.title == title }
        return Panel(players ? "Player Stats" : "Team Stats") {
            if !lines.isEmpty {
                Picker("Stats", selection: $showPlayers) {
                    Text("Team").tag(false)
                    Text("Players").tag(true)
                }
                .pickerStyle(.segmented)
            }
            if players {
                Picker("Team", selection: $playerSide) {
                    Text(game.away.school.name).tag(0)
                    Text(game.home.school.name).tag(1)
                }
                .pickerStyle(.segmented)
                if titles.count > 1 { groupChips(titles, selected: title) }
                if let group {
                    playerTable(group)
                } else {
                    Text("No \(title?.lowercased() ?? "player") stats for \(side == 0 ? game.away.school.name : game.home.school.name).")
                        .font(.footnote)
                        .foregroundStyle(FCTheme.textSecondary)
                }
            } else {
                teamStatRows(lines)
            }
        }
    }

    private func groupChips(_ titles: [String], selected: String?) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(titles, id: \.self) { t in
                    let on = t == selected
                    Button { playerGroup = t } label: {
                        Text(t)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(on ? Color.black : Color.white)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 7)
                            .background(on ? FCTheme.gold : Color.white.opacity(0.08), in: Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    /// The number each sport's table is read by, in bold.
    private static let keyColumns = ["PTS", "YDS", "Yds", "G", "K"]

    /// Names pinned on the left, the stat columns scroll sideways. Starters
    /// in bold, totals last.
    @ViewBuilder
    private func playerTable(_ group: BoxScore.PlayerGroup) -> some View {
        let columns = group.columns
        let key = Self.keyColumns.first { columns.contains($0) }
        HStack(alignment: .top, spacing: 0) {
            VStack(spacing: 0) {
                playerCell("Player", header: true, leading: true)
                ForEach(Array(group.players.enumerated()), id: \.offset) { _, p in
                    playerCell([p.number, p.name].filter { !$0.isEmpty }.joined(separator: "  "),
                               bold: p.starter, leading: true)
                }
                if !group.totals.isEmpty { playerCell("Totals", bold: true, leading: true) }
            }
            .frame(width: 150)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 0) {
                    ForEach(columns, id: \.self) { label in
                        let longest = (group.players.map { $0.values[label] ?? "" }
                            + [group.totals[label] ?? "", BoxScore.shortLabel(label)]).map(\.count).max() ?? 0
                        VStack(spacing: 0) {
                            playerCell(BoxScore.shortLabel(label), header: true)
                            ForEach(Array(group.players.enumerated()), id: \.offset) { _, p in
                                playerCell(p.values[label] ?? "", bold: label == key)
                            }
                            if !group.totals.isEmpty { playerCell(group.totals[label] ?? "", bold: true) }
                        }
                        .frame(width: longest > 5 ? 70 : longest > 3 ? 58 : 40)
                    }
                }
                // Room for the fade below once scrolled to the end.
                .padding(.trailing, 24)
            }
            // Fade the right edge so a cut-off column reads as "more".
            .mask {
                HStack(spacing: 0) {
                    Rectangle()
                    LinearGradient(colors: [.black, .clear], startPoint: .leading, endPoint: .trailing)
                        .frame(width: 24)
                }
            }
        }
        let hint = [group.players.contains(where: \.starter) ? "Starters in bold." : nil,
                    columns.count > 4 ? "Slide the numbers sideways for more." : nil].compactMap { $0 }
        if !hint.isEmpty {
            Text(hint.joined(separator: " "))
                .font(.caption2)
                .foregroundStyle(FCTheme.textSecondary)
        }
    }

    private func playerCell(_ text: String, header: Bool = false, bold: Bool = false, leading: Bool = false) -> some View {
        Text(text)
            .font(header ? .caption.weight(.bold) : .subheadline.weight(bold ? .bold : .regular).monospacedDigit())
            .foregroundStyle(header ? FCTheme.textSecondary : Color.white)
            .lineLimit(1)
            .frame(maxWidth: .infinity, alignment: leading ? .leading : .trailing)
            .frame(height: 30)
    }

    private func teamStats(_ lines: [StatLine]) -> some View {
        Panel("Team Stats") { teamStatRows(lines) }
    }

    @ViewBuilder
    private func teamStatRows(_ lines: [StatLine]) -> some View {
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

    /// The game's box score page (SIDEARM or PrestoSports): once when final,
    /// every minute while the game is on.
    private func loadBoxScore() async {
        guard let url = await FCSportsAPI.resolveBoxScoreURL(for: game) else { return }
        while !Task.isCancelled {
            let status = model.current(game).status
            guard status != .upcoming else { return }
            if let parsed = try? await FCSportsAPI.fetchBoxScore(from: url) { box = parsed }
            guard status == .live else { return }
            try? await Task.sleep(for: .seconds(60))
        }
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
