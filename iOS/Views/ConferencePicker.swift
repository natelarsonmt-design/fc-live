import SwiftUI

/// The conference selector the launch animation zooms into: favorites on top
/// for one tap, and a wheel of every conference to spin through. Tap a row to
/// bring it to the middle, tap the middle row (or Go) to open it.
/// Same layout as the Android app (ui/ConferencePicker.kt).
struct ConferencePicker: View {
    @EnvironmentObject private var model: AppModel
    @ObservedObject var favorites: FavoritesStore
    var onPick: (Conference) -> Void

    @State private var centered: String?

    private let rowHeight: CGFloat = 72
    private let visibleRows: CGFloat = 5
    private static let moreID = "more"

    private var chosen: Conference? { Conferences.byID(centered) }

    var body: some View {
        VStack(spacing: 0) {
            BrandMark(size: 52)
                .padding(.top, 20)
            Text("Choose your conference")
                .font(.title2.weight(.black))
                .padding(.top, 10)
            Text("Spin the wheel or tap a favorite")
                .font(.subheadline)
                .foregroundStyle(FCTheme.textSecondary)

            favoritesRow
                .padding(.top, 22)

            wheel
                .padding(.top, 18)

            Spacer(minLength: 12)

            Button {
                if let chosen { onPick(chosen) }
            } label: {
                Text(chosen.map { "Go to \($0.shortName)" } ?? "More coming soon")
                    .font(.headline)
                    .frame(maxWidth: .infinity, minHeight: 52)
                    .background(chosen == nil ? FCTheme.surface : FCTheme.gold, in: Capsule())
                    .foregroundStyle(chosen == nil ? FCTheme.textSecondary : .black)
            }
            .disabled(chosen == nil)
            .padding(.horizontal, 20)
            .padding(.bottom, 16)
        }
        .background(FCTheme.background.ignoresSafeArea())
        .onAppear { if centered == nil { centered = model.conference.id } }
    }

    // MARK: favorites

    private var favoritesRow: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("YOUR CONFERENCES")
                .font(.caption.weight(.black))
                .kerning(1.2)
                .foregroundStyle(FCTheme.gold)
                .padding(.horizontal, 20)
            let favs = Edition.conferences.filter { favorites.contains($0.id) }
            if favs.isEmpty {
                Text("Tap ☆ on a conference to keep it here.")
                    .font(.footnote)
                    .foregroundStyle(FCTheme.textSecondary)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 10)
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        ForEach(favs) { c in
                            Button { onPick(c) } label: {
                                HStack(spacing: 8) {
                                    ConferenceBadge(conference: c, size: 30)
                                    Text(c.shortName).font(.subheadline.weight(.bold))
                                }
                                .padding(.leading, 6)
                                .padding(.trailing, 14)
                                .padding(.vertical, 6)
                                .background(FCTheme.surface, in: Capsule())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 20)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: wheel

    private var wheel: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 18)
                .fill(FCTheme.surface)
                .overlay(RoundedRectangle(cornerRadius: 18).stroke(FCTheme.gold, lineWidth: 1.5))
                .frame(height: rowHeight)

            ScrollView(.vertical, showsIndicators: false) {
                LazyVStack(spacing: 0) {
                    ForEach(Edition.conferences) { c in
                        wheelRow(id: c.id) { conferenceRow(c) }
                    }
                    wheelRow(id: Self.moreID) {
                        Text("More NAIA conferences coming soon")
                            .font(.subheadline)
                            .foregroundStyle(FCTheme.textSecondary)
                            .frame(maxWidth: .infinity)
                    }
                }
                .scrollTargetLayout()
            }
            .contentMargins(.vertical, rowHeight * (visibleRows - 1) / 2, for: .scrollContent)
            .scrollTargetBehavior(.viewAligned)
            .scrollPosition(id: $centered, anchor: .center)
            .sensoryFeedback(.selection, trigger: centered)
        }
        .frame(height: rowHeight * visibleRows)
        .padding(.horizontal, 16)
    }

    /// One wheel row; tilts and fades with its distance from the middle.
    private func wheelRow<Content: View>(id: String, @ViewBuilder content: () -> Content) -> some View {
        HStack(spacing: 12) { content() }
            .padding(.horizontal, 14)
            .frame(height: rowHeight)
            .contentShape(Rectangle())
            .onTapGesture {
                if centered == id, let c = Conferences.byID(id) {
                    onPick(c)
                } else {
                    withAnimation(.snappy) { centered = id }
                }
            }
            .scrollTransition(.interactive.threshold(.centered), axis: .vertical) { content, phase in
                content
                    .rotation3DEffect(.degrees(phase.value * -38), axis: (x: 1, y: 0, z: 0), perspective: 0.6)
                    .scaleEffect(1 - abs(phase.value) * 0.14)
                    .opacity(1 - abs(phase.value) * 0.55)
            }
            .id(id)
    }

    private func conferenceRow(_ c: Conference) -> some View {
        Group {
            ConferenceBadge(conference: c, size: 40)
            VStack(alignment: .leading, spacing: 2) {
                Text(c.name).font(.headline).lineLimit(1)
                Text(c.region).font(.caption).foregroundStyle(FCTheme.textSecondary).lineLimit(1)
            }
            Spacer(minLength: 0)
            let fav = favorites.contains(c.id)
            Button { favorites.toggle(id: c.id) } label: {
                Image(systemName: fav ? "star.fill" : "star")
                    .font(.title3)
                    .foregroundStyle(FCTheme.gold)
                    .frame(width: 44, height: 44)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(fav ? "Remove \(c.shortName) from favorites" : "Add \(c.shortName) to favorites")
        }
    }
}

/// A conference's monogram in its color (no conference logos, like schools).
struct ConferenceBadge: View {
    let conference: Conference
    var size: CGFloat = 40

    var body: some View {
        Circle()
            .fill(Color(hex: conference.colorHex))
            .overlay(Circle().stroke(.white.opacity(0.3), lineWidth: 1))
            .overlay(
                Text(conference.abbreviation)
                    .font(.system(size: size * 0.3, weight: .black))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
            )
            .frame(width: size, height: size)
            .accessibilityHidden(true)
    }
}

/// Reopens the conference selector (Home's top-left badge).
private struct SwitchConferenceKey: EnvironmentKey {
    static let defaultValue: () -> Void = {}
}

extension EnvironmentValues {
    var switchConference: () -> Void {
        get { self[SwitchConferenceKey.self] }
        set { self[SwitchConferenceKey.self] = newValue }
    }
}
