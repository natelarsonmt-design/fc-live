import Foundation

/// Every school in this edition, for the Schools side of the launch wheel:
/// each with the conference it plays in (the one it is a full member of, else
/// the first that lists it as an affiliate), in alphabetical order.
/// Same as android/.../data/SchoolDirectory.kt.
enum SchoolDirectory {
    struct Entry: Identifiable {
        let school: School
        let conference: Conference
        var id: String { school.id }
        /// The letter it files under on the A–Z bar.
        var initial: Character {
            school.name.trimmingCharacters(in: .whitespaces).uppercased().first ?? "#"
        }
    }

    static let all: [Entry] = build(Edition.conferences)

    static func build(_ conferences: [Conference]) -> [Entry] {
        let sets = conferences.map { ($0, SampleData.set(for: $0).schools) }
        var home: [String: Entry] = [:]
        for (c, schools) in sets {
            for s in schools where c.fullMembers.contains(s.id) && home[s.id] == nil {
                home[s.id] = Entry(school: s, conference: c)
            }
        }
        for (c, schools) in sets {
            for s in schools where c.affiliates[s.id] != nil && home[s.id] == nil {
                home[s.id] = Entry(school: s, conference: c)
            }
        }
        return home.values.sorted {
            $0.school.name.localizedCaseInsensitiveCompare($1.school.name) == .orderedAscending
        }
    }

    static func entry(_ id: String?) -> Entry? { all.first { $0.school.id == id } }

    /// Schools whose name, nickname, abbreviation or conference contain
    /// every word typed ("carroll", "saints", "whac", "st francis").
    static func search(_ query: String, in entries: [Entry] = all) -> [Entry] {
        let words = query.lowercased().split(whereSeparator: \.isWhitespace).map(String.init)
        guard !words.isEmpty else { return entries }
        return entries.filter { e in
            let text = [
                e.school.name, e.school.nickname, e.school.abbreviation,
                e.conference.shortName, e.conference.name, e.conference.abbreviation,
            ].joined(separator: " ").lowercased()
            return words.allSatisfy { text.contains($0) }
        }
    }
}
