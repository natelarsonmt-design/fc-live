import SwiftUI

struct StandingsView: View {
    @EnvironmentObject private var model: AppModel
    @State private var selection = 0

    var body: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(alignment: .leading, spacing: 30) {
                Text("Conference Standings")
                    .font(.system(size: 44, weight: .heavy))
                    .padding(.top, 40)

                HStack(spacing: 14) {
                    ForEach(Array(model.standings.enumerated()), id: \.offset) { index, table in
                        Button("\(table.sport.rawValue)") { selection = index }
                            .buttonStyle(PillTabStyle(selected: selection == index))
                    }
                    Spacer()
                }
                .focusSection()

                if model.standings.indices.contains(selection) {
                    StandingsTableView(table: model.standings[selection])
                }
            }
            .padding(.horizontal, 60)
            .padding(.bottom, 80)
        }
    }
}

struct StandingsTableView: View {
    let table: StandingsTable
    @EnvironmentObject private var favorites: FavoritesStore

    var body: some View {
        VStack(alignment: .leading, spacing: 26) {
            Text("\(table.season) \(table.sport.rawValue)")
                .font(.system(size: 26, weight: .semibold))
                .foregroundStyle(FCTheme.textSecondary)

            ForEach(table.divisions, id: \.self) { division in
                VStack(alignment: .leading, spacing: 12) {
                    if !division.isEmpty {
                        Text("\(division) Division")
                            .font(.system(size: 28, weight: .bold))
                            .foregroundStyle(FCTheme.gold)
                    }

                    header

                    ForEach(rows(in: division)) { row in
                        HStack(spacing: 18) {
                            SchoolBadge(school: row.school, size: 48)
                            if let rank = row.rank {
                                Text("#\(rank)")
                                    .font(.system(size: 19, weight: .bold))
                                    .foregroundStyle(FCTheme.gold)
                                    .frame(width: 56, alignment: .leading)
                            } else {
                                Color.clear.frame(width: 56, height: 1)
                            }
                            Text(row.school.name + (row.clinched ? "  ✻" : ""))
                                .font(.system(size: 25, weight: .semibold))
                            if favorites.isFavorite(row.school) {
                                Image(systemName: "star.fill")
                                    .font(.system(size: 17))
                                    .foregroundStyle(FCTheme.gold)
                            }
                            Spacer()
                            Text(row.conferenceRecord)
                                .frame(width: 130, alignment: .trailing)
                            Text(row.overallRecord)
                                .frame(width: 130, alignment: .trailing)
                        }
                        .font(.system(size: 24, weight: .medium))
                        .monospacedDigit()
                        .padding(.horizontal, 26)
                        .padding(.vertical, 14)
                        .background(FCTheme.surface)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                    }
                }
            }

            Text("✻ clinched division · rankings are NAIA national polls")
                .font(.system(size: 17))
                .foregroundStyle(FCTheme.textSecondary)
        }
        .foregroundStyle(.white)
    }

    private var header: some View {
        HStack {
            Spacer()
            Text("CONF").frame(width: 130, alignment: .trailing)
            Text("OVERALL").frame(width: 130, alignment: .trailing)
        }
        .font(.system(size: 17, weight: .bold))
        .kerning(1)
        .foregroundStyle(FCTheme.textSecondary)
        .padding(.horizontal, 26)
    }

    private func rows(in division: String) -> [StandingRow] {
        table.rows.filter { $0.division == division }
    }
}
