import SwiftUI

struct SearchView: View {
    @EnvironmentObject private var model: AppModel
    @State private var query = ""

    var body: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(alignment: .leading, spacing: 36) {
                matchingSchools
                matchingGames
                matchingNews

                if query.trimmingCharacters(in: .whitespaces).isEmpty {
                    Text("Search teams, matchups, and stories")
                        .font(.system(size: 24))
                        .foregroundStyle(FCTheme.textSecondary)
                        .frame(maxWidth: .infinity)
                        .padding(.top, 80)
                } else if schools.isEmpty && games.isEmpty && news.isEmpty {
                    Text("No matches for “\(query)”")
                        .font(.system(size: 24))
                        .foregroundStyle(FCTheme.textSecondary)
                        .frame(maxWidth: .infinity)
                        .padding(.top, 80)
                }
            }
            .padding(.horizontal, 60)
            .padding(.bottom, 80)
        }
        .searchable(text: $query, prompt: "Teams, games, news…")
        .gameDestinations()
    }

    // MARK: results

    private var normalized: String {
        query.trimmingCharacters(in: .whitespaces).lowercased()
    }

    private var schools: [School] {
        guard !normalized.isEmpty else { return [] }
        return model.schools.filter {
            $0.name.lowercased().contains(normalized)
                || $0.nickname.lowercased().contains(normalized)
                || $0.abbreviation.lowercased().contains(normalized)
        }
    }

    private var games: [Game] {
        guard !normalized.isEmpty else { return [] }
        return model.games.filter {
            $0.longTitle.lowercased().contains(normalized)
                || $0.sport.rawValue.lowercased().contains(normalized)
        }
    }

    private var news: [NewsItem] {
        guard !normalized.isEmpty else { return [] }
        return model.news.filter { $0.headline.lowercased().contains(normalized) }
    }

    @ViewBuilder
    private var matchingSchools: some View {
        if !schools.isEmpty {
            VStack(alignment: .leading, spacing: 18) {
                Text("Schools")
                    .font(.system(size: 30, weight: .bold))
                    .foregroundStyle(.white)
                ScrollView(.horizontal, showsIndicators: false) {
                    LazyHStack(spacing: 28) {
                        ForEach(schools) { school in
                            VStack(spacing: 12) {
                                SchoolBadge(school: school, size: 110)
                                Text(school.name)
                                    .font(.system(size: 20, weight: .semibold))
                                    .foregroundStyle(.white)
                            }
                            .padding(16)
                        }
                    }
                    .padding(.vertical, 10)
                }
            }
        }
    }

    @ViewBuilder
    private var matchingGames: some View {
        if !games.isEmpty {
            GameRow(title: "Games", games: games)
        }
    }

    @ViewBuilder
    private var matchingNews: some View {
        if !news.isEmpty {
            VStack(alignment: .leading, spacing: 18) {
                Text("News")
                    .font(.system(size: 30, weight: .bold))
                    .foregroundStyle(.white)
                ForEach(news) { item in
                    NavigationLink(value: item) {
                        Text(item.headline)
                            .font(.system(size: 23, weight: .semibold))
                            .foregroundStyle(.white)
                            .multilineTextAlignment(.leading)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(22)
                            .background(FCTheme.surface)
                            .clipShape(RoundedRectangle(cornerRadius: 16))
                    }
                    .buttonStyle(.card)
                }
            }
        }
    }
}
