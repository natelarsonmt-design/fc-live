import SwiftUI

// MARK: - Small pieces shared by the phone screens

/// Stands in for a screen's content until there is some: "Loading…" before
/// the first load finishes, "Couldn't reach …" (with Try again) when it
/// failed, otherwise a plain note that there's nothing to show yet.
/// Same card as Android's LoadStatus (ui/Components.kt).
struct LoadStatus: View {
    @EnvironmentObject private var model: AppModel
    var empty = "Nothing scheduled right now."

    var body: some View {
        VStack(spacing: 10) {
            if model.lastRefreshed == nil {
                ProgressView().tint(FCTheme.gold)
                Text("Loading the \(model.conference.name)…")
                    .font(.subheadline)
                    .foregroundStyle(FCTheme.textSecondary)
            } else if !model.usingLiveData {
                Image(systemName: "wifi.exclamationmark")
                    .font(.title2)
                    .foregroundStyle(FCTheme.gold)
                Text("Couldn't reach the \(model.conference.name)")
                    .font(.headline)
                Text("Check your connection, then try again.")
                    .font(.footnote)
                    .foregroundStyle(FCTheme.textSecondary)
                Button("Try again") { Task { await model.refresh() } }
                    .buttonStyle(.borderedProminent)
                    .tint(FCTheme.gold)
                    .foregroundStyle(.black)
            } else {
                Text(empty)
                    .font(.subheadline)
                    .foregroundStyle(FCTheme.textSecondary)
            }
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
        .padding(.vertical, 28)
        .padding(.horizontal, 16)
        .background(FCTheme.surface, in: RoundedRectangle(cornerRadius: 14))
    }
}

struct LiveTag: View {
    var body: some View {
        HStack(spacing: 4) {
            Circle().fill(.white).frame(width: 6, height: 6)
            Text("LIVE").font(.system(size: 11, weight: .heavy)).kerning(1)
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 7)
        .padding(.vertical, 3)
        .background(FCTheme.live, in: RoundedRectangle(cornerRadius: 5))
    }
}

/// A titled panel on the game page ("SCORE BY PERIOD", "TEAM STATS", ...).
struct Panel<Content: View>: View {
    let title: String
    let content: Content

    init(_ title: String, @ViewBuilder content: () -> Content) {
        self.title = title
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title.uppercased())
                .font(.system(size: 12, weight: .heavy))
                .kerning(1.2)
                .foregroundStyle(FCTheme.gold)
            content
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(FCTheme.surface, in: RoundedRectangle(cornerRadius: 16))
    }
}

extension Game {
    /// "2nd Half · 8:42", "Final", "Sat 7:00 PM".
    var statusLine: String {
        switch status {
        case .live:
            return period ?? "Live"
        case .finished:
            if let p = period, p.lowercased().hasPrefix("final") { return p }
            return "Final"
        case .upcoming:
            if allDay { return date.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day()) }
            return date.formatted(.dateTime.weekday(.abbreviated).hour().minute())
        }
    }

    /// Doubleheader picker label: "Women's · Final", "Men's · 2nd Half".
    var doubleheaderLabel: String {
        let who = sport == .womensBasketball ? "Women's" : "Men's"
        switch status {
        case .live: return "\(who) · \(period ?? "Live")"
        case .finished: return "\(who) · Final"
        case .upcoming: return "\(who) · \(date.formatted(date: .omitted, time: .shortened))"
        }
    }

    var showsScores: Bool { status != .upcoming }

    func isWinner(_ side: GameTeamSide) -> Bool {
        guard status == .finished, let a = away.score, let h = home.score, a != h else { return false }
        return side == (a > h ? away : home)
    }
}

/// One team on a card or row: badge, rank, name, score.
struct TeamLine: View {
    let side: GameTeamSide
    let game: Game
    var badge: CGFloat = 28
    var nameFont: Font = .subheadline.weight(.semibold)
    var useShortName = false

    var body: some View {
        HStack(spacing: 10) {
            SchoolBadge(school: side.school, size: badge)
            if let rank = side.rank {
                Text("#\(rank)")
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(FCTheme.gold)
            }
            Text(useShortName ? side.school.abbreviation : side.school.name)
                .font(nameFont)
                .lineLimit(1)
            Spacer(minLength: 6)
            if game.showsScores, let score = side.score {
                Text("\(score)")
                    .font(.headline.monospacedDigit())
                    .foregroundStyle(game.status == .finished && !game.isWinner(side)
                                     ? FCTheme.textSecondary : .white)
            }
        }
    }
}

/// A meet on a card or row: its name, then each conference team's finish
/// ("3rd of 11 Teams"), best first.
struct MeetLines: View {
    let game: Game
    var max: Int
    var badge: CGFloat = 26

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(game.meet ?? "")
                .font(.subheadline.weight(.bold))
                .lineLimit(2)
            ForEach(game.entries.prefix(max), id: \.school.id) { entry in
                HStack(spacing: 10) {
                    SchoolBadge(school: entry.school, size: badge)
                    Text(entry.school.name)
                        .font(.subheadline.weight(.semibold))
                        .lineLimit(1)
                    Spacer(minLength: 6)
                    if let result = entry.result {
                        Text(result)
                            .font(.caption)
                            .foregroundStyle(FCTheme.textSecondary)
                            .lineLimit(1)
                    }
                }
            }
            if game.entries.count > max {
                Text("+\(game.entries.count - max) more")
                    .font(.caption)
                    .foregroundStyle(FCTheme.textSecondary)
            }
        }
    }
}

/// Poster card for the horizontal rows on Home.
struct GameCard: View {
    let game: Game

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                Image(systemName: game.sport.icon)
                Text(game.sport.rawValue).lineLimit(1)
                Spacer(minLength: 4)
                if game.status == .live { LiveTag() }
            }
            .font(.caption.weight(.semibold))
            .foregroundStyle(FCTheme.textSecondary)

            if game.isMeet {
                MeetLines(game: game, max: 2)
            } else {
                TeamLine(side: game.away, game: game)
                TeamLine(side: game.home, game: game)
            }

            HStack {
                Text(game.statusLine)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(game.status == .live ? FCTheme.gold : FCTheme.textSecondary)
                Spacer()
                if game.isWatchable {
                    Image(systemName: "play.tv.fill")
                        .font(.caption)
                        .foregroundStyle(FCTheme.textSecondary)
                }
            }
        }
        .padding(14)
        .frame(width: 270, alignment: .leading)
        .background(
            LinearGradient(colors: [game.home.school.color.opacity(0.55), FCTheme.surface],
                           startPoint: .topLeading, endPoint: .bottomTrailing),
            in: RoundedRectangle(cornerRadius: 16)
        )
        .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(.white.opacity(0.08)))
    }
}

/// Full-width row for Scores and team schedules.
struct GameRow: View {
    let game: Game

    var body: some View {
        HStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 8) {
                if game.isMeet {
                    MeetLines(game: game, max: 4)
                } else {
                    TeamLine(side: game.away, game: game, badge: 26)
                    TeamLine(side: game.home, game: game, badge: 26)
                }
            }
            VStack(alignment: .trailing, spacing: 4) {
                if game.status == .live { LiveTag() }
                Text(game.status != .upcoming ? game.statusLine
                     : game.allDay ? "All day"
                     : game.date.formatted(date: .omitted, time: .shortened))
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(game.status == .live ? FCTheme.gold : FCTheme.textSecondary)
                Text(game.sport.rawValue)
                    .font(.caption2)
                    .foregroundStyle(FCTheme.textSecondary)
                    .lineLimit(1)
            }
            .frame(width: 92, alignment: .trailing)
        }
        .padding(.vertical, 4)
    }
}
