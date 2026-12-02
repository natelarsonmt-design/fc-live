import SwiftUI

/// Plex-style sidebar: a slim icon rail that expands into a floating panel
/// with labels when focus moves into it.
struct SidebarView: View {
    @Binding var destination: Destination
    let expanded: Bool
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var favorites: FavoritesStore

    private let railWidth: CGFloat = 110
    private let panelWidth: CGFloat = 440

    var body: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(alignment: .leading, spacing: 10) {
                header
                    .padding(.bottom, 14)

                item(.search, icon: "magnifyingglass", label: "Search")
                item(.home, icon: "house.fill", label: "Home")
                item(.scores, icon: "sportscourt.fill", label: "Scores")
                item(.standings, icon: "list.number", label: "Standings")
                item(.news, icon: "newspaper.fill", label: "News")

                sectionLabel("Sports")
                ForEach(mainSports) { sport in
                    item(.sport(sport), icon: sport.icon, label: sport.rawValue)
                }

                sectionLabel("Schools")
                ForEach(model.schools) { school in
                    schoolItem(school)
                }

                sectionLabel("")
                item(.settings, icon: "gearshape.fill", label: "Settings")
            }
            .padding(.vertical, 40)
            .padding(.horizontal, 20)
        }
        .frame(width: expanded ? panelWidth : railWidth, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 28)
                .fill(.ultraThinMaterial)
                .opacity(expanded ? 1 : 0)
                .padding(.vertical, 24)
        )
        .padding(.leading, 24)
        .animation(.spring(response: 0.35, dampingFraction: 0.86), value: expanded)
    }

    private var mainSports: [Sport] {
        [.football, .mensBasketball, .womensBasketball, .volleyball, .baseball, .softball]
    }

    // MARK: pieces

    private var header: some View {
        VStack(alignment: .leading, spacing: 12) {
            // The conference wagon logo (light-background artwork, so it
            // sits on a white card); the gold FC crest is the offline fallback.
            AsyncImage(url: FCTheme.conferenceLogoURL) { phase in
                if let image = phase.image {
                    image
                        .resizable()
                        .scaledToFit()
                        .padding(expanded ? 12 : 5)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .background(
                            RoundedRectangle(cornerRadius: expanded ? 16 : 10)
                                .fill(Color.white)
                        )
                } else {
                    crest
                }
            }
            .frame(width: expanded ? 200 : 64, height: expanded ? 136 : 44)

            if expanded {
                Text("FC LIVE")
                    .font(.system(size: 26, weight: .heavy))
                    .kerning(1)
                    .transition(.opacity)
            }
        }
        .padding(.leading, 6)
    }

    private var crest: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 12)
                .fill(LinearGradient(colors: [FCTheme.gold, FCTheme.gold.opacity(0.7)],
                                     startPoint: .top, endPoint: .bottom))
            Text("FC")
                .font(.system(size: expanded ? 34 : 20, weight: .black, design: .rounded))
                .foregroundStyle(FCTheme.background)
        }
    }

    private func sectionLabel(_ text: String) -> some View {
        HStack(spacing: 10) {
            if expanded && !text.isEmpty {
                Text(text.uppercased())
                    .font(.system(size: 16, weight: .semibold))
                    .kerning(1.5)
                    .foregroundStyle(FCTheme.textSecondary)
            }
            Rectangle()
                .fill(Color.white.opacity(0.18))
                .frame(height: 1)
        }
        .padding(.top, 18)
        .padding(.bottom, 6)
        .padding(.horizontal, 6)
    }

    private func item(_ dest: Destination, icon: String, label: String) -> some View {
        Button {
            destination = dest
        } label: {
            HStack(spacing: 16) {
                Image(systemName: icon)
                    .font(.system(size: 24, weight: .semibold))
                    .frame(width: 44)
                if expanded {
                    Text(label)
                        .font(.system(size: 24, weight: .semibold))
                        .lineLimit(1)
                    Spacer(minLength: 0)
                }
            }
            .padding(.vertical, 12)
            .padding(.horizontal, 10)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .buttonStyle(SidebarButtonStyle(selected: destination == dest))
    }

    private func schoolItem(_ school: School) -> some View {
        Button {
            destination = .school(school)
        } label: {
            HStack(spacing: 16) {
                SchoolBadge(school: school, size: 44)
                if expanded {
                    Text(school.name)
                        .font(.system(size: 23, weight: .semibold))
                        .lineLimit(1)
                    Spacer(minLength: 0)
                    if favorites.isFavorite(school) {
                        Image(systemName: "star.fill")
                            .font(.system(size: 18))
                            .foregroundStyle(FCTheme.gold)
                    }
                }
            }
            .padding(.vertical, 10)
            .padding(.horizontal, 10)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .buttonStyle(SidebarButtonStyle(selected: destination == .school(school)))
    }
}

/// Pill highlight that mirrors Plex's focused sidebar rows.
struct SidebarButtonStyle: ButtonStyle {
    let selected: Bool
    @Environment(\.isFocused) private var isFocused

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(isFocused ? FCTheme.background : (selected ? FCTheme.gold : .white))
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(isFocused ? Color.white : Color.white.opacity(selected ? 0.12 : 0))
            )
            .scaleEffect(isFocused ? 1.03 : 1)
            .animation(.easeOut(duration: 0.15), value: isFocused)
    }
}
