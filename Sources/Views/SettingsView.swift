import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var favorites: FavoritesStore
    @AppStorage("fclive.notifyMyTeams") private var notifyMyTeams = true
    @AppStorage("fclive.notifyClose") private var notifyCloseGames = false
    @AppStorage("fclive.scoresOnCards") private var showScoresOnCards = true

    var body: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(alignment: .leading, spacing: 40) {
                Text("Settings")
                    .font(.system(size: 44, weight: .heavy))
                    .padding(.top, 40)

                section("My Teams") {
                    Text("Pick your schools — their games surface first everywhere.")
                        .font(.system(size: 19))
                        .foregroundStyle(FCTheme.textSecondary)
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 380), spacing: 20)], spacing: 20) {
                        ForEach(model.schools) { school in
                            Button {
                                favorites.toggle(school)
                            } label: {
                                HStack(spacing: 14) {
                                    SchoolBadge(school: school, size: 52)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(school.name)
                                            .font(.system(size: 22, weight: .semibold))
                                        Text(school.nickname)
                                            .font(.system(size: 16))
                                            .foregroundStyle(FCTheme.textSecondary)
                                    }
                                    Spacer()
                                    Image(systemName: favorites.isFavorite(school) ? "star.fill" : "star")
                                        .font(.system(size: 22))
                                        .foregroundStyle(favorites.isFavorite(school) ? FCTheme.gold : .white.opacity(0.4))
                                }
                                .padding(.horizontal, 18)
                                .padding(.vertical, 12)
                            }
                            .buttonStyle(.card)
                        }
                    }
                }

                section("Notifications") {
                    Toggle("Game start alerts for My Teams", isOn: $notifyMyTeams)
                    Toggle("Close-game alerts (any conference game)", isOn: $notifyCloseGames)
                    Text("Delivered once the companion notification service is wired up.")
                        .font(.system(size: 17))
                        .foregroundStyle(FCTheme.textSecondary)
                }
                .font(.system(size: 24, weight: .semibold))

                section("Experience") {
                    Toggle("Show scores on game cards (off = spoiler-free)", isOn: $showScoresOnCards)
                }
                .font(.system(size: 24, weight: .semibold))

                section("About") {
                    infoRow("App", Brand.name)
                    infoRow("Coverage", "Frontier Conference (more NAIA conferences coming)")
                    infoRow("Data", "Public conference & school sites (fcsports.org, SIDEARM Stats)")
                    infoRow("Video", "School streams via YouTube · HLS when available")
                    infoRow("Status", model.usingLiveData ? "Live data connected" : "Demo data")
                    if let refreshed = model.lastRefreshed {
                        infoRow("Last refresh", refreshed.formatted(.dateTime.hour().minute().second()))
                    }
                    Text(Brand.disclaimer)
                        .font(.system(size: 17))
                        .foregroundStyle(FCTheme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.top, 8)
                }
            }
            .padding(.horizontal, 60)
            .padding(.bottom, 80)
            .foregroundStyle(.white)
        }
    }

    private func section(_ title: String, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 18) {
            Text(title)
                .font(.system(size: 30, weight: .bold))
                .foregroundStyle(FCTheme.gold)
            VStack(alignment: .leading, spacing: 16) {
                content()
            }
            .padding(26)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(FCTheme.surface)
            .clipShape(RoundedRectangle(cornerRadius: 18))
        }
    }

    private func infoRow(_ label: String, _ value: String) -> some View {
        HStack {
            Text(label)
                .font(.system(size: 20, weight: .semibold))
                .foregroundStyle(FCTheme.textSecondary)
                .frame(width: 260, alignment: .leading)
            Text(value)
                .font(.system(size: 20))
        }
    }
}
