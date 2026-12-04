import SwiftUI

/// The selector the launch animation zooms into, with two wheels: every
/// conference, or every school (opening a school opens its conference).
/// Favorites sit on top of each for one tap; the school stars are the same
/// favorites as My Teams. Tap a row to bring it to the middle, tap the middle
/// row (or Go) to open it. Same layout as the Android app (ui/ConferencePicker.kt).
struct ConferencePicker: View {
    @EnvironmentObject private var model: AppModel
    /// Favorite schools (My Teams).
    @EnvironmentObject private var teamFavorites: FavoritesStore
    /// Favorite conferences.
    @ObservedObject var favorites: FavoritesStore
    var onPick: (Conference) -> Void

    @State private var bySchool = false
    @State private var centeredConference: String?
    @State private var centeredSchool: String?
    @State private var query = ""
    @FocusState private var searching: Bool

    private let rowHeight: CGFloat = 72
    private let maxVisibleRows: CGFloat = 5

    private var shownSchools: [SchoolDirectory.Entry] { SchoolDirectory.search(query) }
    private var chosenConference: Conference? { Conferences.byID(centeredConference) }
    private var chosenSchool: SchoolDirectory.Entry? { shownSchools.first { $0.id == centeredSchool } }

    var body: some View {
        VStack(spacing: 0) {
            BrandMark(size: 44)
                .padding(.top, 16)
            Text(bySchool ? "Find your team" : "Choose your conference")
                .font(.title2.weight(.black))
                .padding(.top, 8)
            Text("Spin the wheel or tap a favorite")
                .font(.subheadline)
                .foregroundStyle(FCTheme.textSecondary)

            modeSwitch
                .padding(.top, 14)

            if bySchool {
                schoolSide
            } else {
                conferenceSide
            }

            goButton
        }
        .background(FCTheme.background.ignoresSafeArea())
        .onAppear {
            if centeredConference == nil { centeredConference = model.conference.id }
            if centeredSchool == nil {
                centeredSchool = SchoolDirectory.all.first { $0.conference.id == model.conference.id }?.id
            }
        }
        .onChange(of: query) {
            if chosenSchool == nil { centeredSchool = shownSchools.first?.id }
        }
    }

    // MARK: Conferences | Schools

    private var modeSwitch: some View {
        HStack(spacing: 0) {
            ForEach([false, true], id: \.self) { value in
                let on = value == bySchool
                Button {
                    searching = false
                    withAnimation(.snappy) { bySchool = value }
                } label: {
                    Text(value ? "Schools" : "Conferences")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(on ? Color.black : FCTheme.textSecondary)
                        .frame(maxWidth: .infinity, minHeight: 38)
                        .background(on ? FCTheme.gold : Color.clear, in: Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(on ? .isSelected : [])
            }
        }
        .padding(4)
        .background(FCTheme.surface, in: Capsule())
        .padding(.horizontal, 20)
    }

    // MARK: sides

    private var conferenceSide: some View {
        VStack(spacing: 0) {
            favoritesRow(
                title: "YOUR CONFERENCES",
                hint: "Tap ☆ on a conference to keep it here.",
                items: Edition.conferences.filter { favorites.contains($0.id) },
                name: \.shortName,
                pick: onPick,
                remove: { favorites.toggle(id: $0.id) }
            ) { c in
                ConferenceBadge(conference: c, size: 30)
                Text(c.shortName).font(.subheadline.weight(.bold))
            }
            .padding(.top, 18)

            wheel(Edition.conferences, centered: $centeredConference, pick: onPick) { c in
                ConferenceBadge(conference: c, size: 40)
                VStack(alignment: .leading, spacing: 2) {
                    Text(c.name).font(.headline).lineLimit(1)
                    Text(c.region).font(.caption).foregroundStyle(FCTheme.textSecondary).lineLimit(1)
                }
                Spacer(minLength: 0)
                star(favorites.contains(c.id), name: c.shortName) { favorites.toggle(id: c.id) }
            }
            .padding(.top, 12)
        }
    }

    private var schoolSide: some View {
        VStack(spacing: 0) {
            favoritesRow(
                title: "YOUR TEAMS",
                hint: "Tap ☆ on a school to keep it here. Your teams come first on Home and Scores.",
                items: SchoolDirectory.all.filter { teamFavorites.contains($0.id) },
                name: \.school.name,
                pick: { onPick($0.conference) },
                remove: { teamFavorites.toggle($0.school) }
            ) { e in
                SchoolBadge(school: e.school, size: 30)
                Text(e.school.name).font(.subheadline.weight(.bold)).lineLimit(1)
            }
            .padding(.top, 18)

            searchField
                .padding(.top, 12)

            let shown = shownSchools
            letterBar(available: Set(shown.map(\.initial)))
                .padding(.top, 8)

            if shown.isEmpty {
                Text("No school matches “\(query.trimmingCharacters(in: .whitespaces))”.")
                    .font(.subheadline)
                    .foregroundStyle(FCTheme.textSecondary)
                    .padding(.top, 40)
                    .frame(maxHeight: .infinity, alignment: .top)
            } else {
                wheel(shown, centered: $centeredSchool, pick: { onPick($0.conference) }) { e in
                    SchoolBadge(school: e.school, size: 40)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(e.school.name).font(.headline).lineLimit(1)
                        Text([e.school.nickname, e.conference.shortName].filter { !$0.isEmpty }.joined(separator: " · "))
                            .font(.caption).foregroundStyle(FCTheme.textSecondary).lineLimit(1)
                    }
                    Spacer(minLength: 0)
                    star(teamFavorites.contains(e.id), name: e.school.name) { teamFavorites.toggle(e.school) }
                }
                .padding(.top, 4)
            }
        }
    }

    private var goButton: some View {
        let label: String? = bySchool
            ? chosenSchool.map { "Go to \($0.school.name)" }
            : chosenConference.map { "Go to \($0.shortName)" }
        return Button {
            if bySchool {
                if let chosenSchool { onPick(chosenSchool.conference) }
            } else if let chosenConference {
                onPick(chosenConference)
            }
        } label: {
            Text(label ?? " ")
                .font(.headline)
                .lineLimit(1)
                .frame(maxWidth: .infinity, minHeight: 52)
                .background(label == nil ? FCTheme.surface : FCTheme.gold, in: Capsule())
                .foregroundStyle(label == nil ? FCTheme.textSecondary : .black)
        }
        .disabled(label == nil)
        .padding(.horizontal, 20)
        .padding(.top, 12)
        .padding(.bottom, 16)
    }

    // MARK: pieces

    /// Favorites as one-tap chips, each with an × to remove it, or a hint
    /// when there are none.
    private func favoritesRow<Item: Identifiable, Chip: View>(
        title: String,
        hint: String,
        items: [Item],
        name: @escaping (Item) -> String,
        pick: @escaping (Item) -> Void,
        remove: @escaping (Item) -> Void,
        @ViewBuilder chip: @escaping (Item) -> Chip
    ) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.caption.weight(.black))
                .kerning(1.2)
                .foregroundStyle(FCTheme.gold)
                .padding(.horizontal, 20)
            if items.isEmpty {
                Text(hint)
                    .font(.footnote)
                    .foregroundStyle(FCTheme.textSecondary)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 10)
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        ForEach(items) { item in
                            HStack(spacing: 2) {
                                Button { pick(item) } label: {
                                    HStack(spacing: 8) { chip(item) }
                                }
                                .buttonStyle(.plain)
                                Button {
                                    withAnimation(.snappy) { remove(item) }
                                } label: {
                                    Image(systemName: "xmark")
                                        .font(.caption.weight(.bold))
                                        .foregroundStyle(FCTheme.textSecondary)
                                        .frame(width: 30, height: 30)
                                        .contentShape(Circle())
                                }
                                .buttonStyle(.plain)
                                .accessibilityLabel("Remove \(name(item)) from favorites")
                            }
                            .padding(.leading, 6)
                            .padding(.trailing, 6)
                            .padding(.vertical, 6)
                            .background(FCTheme.surface, in: Capsule())
                        }
                    }
                    .padding(.horizontal, 20)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// A–Z under the search box: tap a letter, or slide along the bar, to
    /// spin the wheel to the first school with that letter. Letters with no
    /// school are dimmed and jump to the next letter that has one.
    private func letterBar(available: Set<Character>) -> some View {
        let letters = Array("ABCDEFGHIJKLMNOPQRSTUVWXYZ")
        return GeometryReader { geo in
            HStack(spacing: 0) {
                ForEach(letters, id: \.self) { c in
                    Text(String(c))
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(available.contains(c) ? FCTheme.gold : FCTheme.textSecondary.opacity(0.35))
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0).onChanged { drag in
                    let width = max(geo.size.width, 1)
                    let touched = min(max(Int(drag.location.x / width * CGFloat(letters.count)), 0), letters.count - 1)
                    let target = letters[touched...].first { available.contains($0) }
                        ?? letters.last { available.contains($0) }
                    if let target { jump(to: target) }
                }
            )
        }
        .frame(height: 30)
        .padding(.horizontal, 20)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Jump to a letter")
    }

    private func jump(to letter: Character) {
        searching = false
        guard let entry = shownSchools.first(where: { $0.initial == letter }), centeredSchool != entry.id else { return }
        centeredSchool = entry.id
    }

    private var searchField: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(FCTheme.textSecondary)
            TextField("Search \(SchoolDirectory.all.count) schools", text: $query)
                .focused($searching)
                .submitLabel(.search)
                .onSubmit { searching = false }
                .autocorrectionDisabled()
                .textInputAutocapitalization(.never)
            if !query.isEmpty {
                Button {
                    query = ""
                    searching = false
                } label: {
                    Image(systemName: "xmark.circle.fill").foregroundStyle(FCTheme.textSecondary)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Clear search")
            }
        }
        .padding(.horizontal, 12)
        .frame(height: 44)
        .background(FCTheme.surface, in: RoundedRectangle(cornerRadius: 12))
        .padding(.horizontal, 20)
    }

    private func star(_ on: Bool, name: String, toggle: @escaping () -> Void) -> some View {
        Button(action: toggle) {
            Image(systemName: on ? "star.fill" : "star")
                .font(.title3)
                .foregroundStyle(FCTheme.gold)
                .frame(width: 44, height: 44)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(on ? "Remove \(name) from favorites" : "Add \(name) to favorites")
    }

    // MARK: wheel

    /// A spinning wheel of rows with the middle one highlighted, filling the
    /// height left (up to five rows).
    private func wheel<Item: Identifiable, Row: View>(
        _ items: [Item],
        centered: Binding<String?>,
        pick: @escaping (Item) -> Void,
        @ViewBuilder row: @escaping (Item) -> Row
    ) -> some View where Item.ID == String {
        GeometryReader { geo in
            let height = min(geo.size.height, rowHeight * maxVisibleRows)
            ZStack {
                RoundedRectangle(cornerRadius: 18)
                    .fill(FCTheme.surface)
                    .overlay(RoundedRectangle(cornerRadius: 18).stroke(FCTheme.gold, lineWidth: 1.5))
                    .frame(height: rowHeight)

                ScrollView(.vertical, showsIndicators: false) {
                    LazyVStack(spacing: 0) {
                        ForEach(items) { item in
                            wheelRow(id: item.id, centered: centered, pick: { pick(item) }) { row(item) }
                        }
                    }
                    .scrollTargetLayout()
                }
                .contentMargins(.vertical, max(0, (height - rowHeight) / 2), for: .scrollContent)
                .scrollTargetBehavior(.viewAligned)
                .scrollPosition(id: centered, anchor: .center)
                .sensoryFeedback(.selection, trigger: centered.wrappedValue)
            }
            .frame(height: height)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .padding(.horizontal, 16)
    }

    /// One wheel row; tilts and fades with its distance from the middle.
    private func wheelRow<Content: View>(
        id: String,
        centered: Binding<String?>,
        pick: @escaping () -> Void,
        @ViewBuilder content: () -> Content
    ) -> some View {
        HStack(spacing: 12) { content() }
            .padding(.horizontal, 14)
            .frame(height: rowHeight)
            .contentShape(Rectangle())
            .onTapGesture {
                if centered.wrappedValue == id {
                    pick()
                } else {
                    withAnimation(.snappy) { centered.wrappedValue = id }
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
