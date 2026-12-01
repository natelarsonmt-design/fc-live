import SwiftUI

struct NewsView: View {
    var body: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(alignment: .leading, spacing: 28) {
                Text("Top Stories")
                    .font(.system(size: 44, weight: .heavy))
                    .padding(.top, 40)
                NewsContent()
            }
            .padding(.horizontal, 60)
            .padding(.bottom, 80)
        }
        .gameDestinations()
    }
}

/// News list, shared by the News screen and the Home tab.
struct NewsContent: View {
    @EnvironmentObject private var model: AppModel

    var body: some View {
        LazyVStack(spacing: 20) {
            ForEach(model.news) { item in
                NavigationLink(value: item) {
                    HStack(alignment: .top, spacing: 22) {
                        VStack(alignment: .leading, spacing: 10) {
                            HStack(spacing: 10) {
                                if let sport = item.sport {
                                    Image(systemName: sport.icon)
                                        .font(.system(size: 17))
                                        .foregroundStyle(FCTheme.gold)
                                    Text(sport.rawValue.uppercased())
                                        .font(.system(size: 15, weight: .bold))
                                        .kerning(1)
                                        .foregroundStyle(FCTheme.gold)
                                }
                                Text(item.date.formatted(.dateTime.weekday(.wide).month().day()))
                                    .font(.system(size: 15))
                                    .foregroundStyle(FCTheme.textSecondary)
                            }
                            Text(item.headline)
                                .font(.system(size: 26, weight: .bold))
                                .multilineTextAlignment(.leading)
                            if !item.summary.isEmpty {
                                Text(item.summary)
                                    .font(.system(size: 19))
                                    .foregroundStyle(FCTheme.textSecondary)
                                    .lineLimit(2)
                                    .multilineTextAlignment(.leading)
                            }
                        }
                        Spacer(minLength: 0)
                        Image(systemName: "chevron.right")
                            .font(.system(size: 20, weight: .semibold))
                            .foregroundStyle(FCTheme.textSecondary)
                            .padding(.top, 10)
                    }
                    .padding(26)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(FCTheme.surface)
                    .clipShape(RoundedRectangle(cornerRadius: 18))
                }
                .buttonStyle(.card)
            }
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 4)
    }
}

struct NewsDetailView: View {
    let item: NewsItem

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 26) {
                if let sport = item.sport {
                    Label(sport.rawValue.uppercased(), systemImage: sport.icon)
                        .font(.system(size: 20, weight: .bold))
                        .kerning(1)
                        .foregroundStyle(FCTheme.gold)
                }
                Text(item.headline)
                    .font(.system(size: 46, weight: .heavy))
                    .multilineTextAlignment(.leading)
                Text(item.date.formatted(.dateTime.weekday(.wide).month(.wide).day().year().hour().minute()))
                    .font(.system(size: 20))
                    .foregroundStyle(FCTheme.textSecondary)
                Divider().overlay(Color.white.opacity(0.2))
                Text(item.summary.isEmpty ? "Full story at fcsports.org" : item.summary)
                    .font(.system(size: 26))
                    .lineSpacing(8)
                if item.link != nil {
                    Text("Read the full story on fcsports.org")
                        .font(.system(size: 19))
                        .foregroundStyle(FCTheme.sky)
                }
            }
            .padding(.horizontal, 120)
            .padding(.vertical, 60)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .foregroundStyle(.white)
        .background(FCTheme.background)
    }
}
