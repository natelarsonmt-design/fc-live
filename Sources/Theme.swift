import SwiftUI

// MARK: - FC Live theme
// Plex-style dark canvas with a Frontier Conference identity.

enum FCTheme {
    /// Official conference wagon logo (light-background artwork)
    static let conferenceLogoURL = URL(string: "https://fcsports.org/images/logos/site/site.png")

    /// Deep navy canvas behind everything
    static let background = Color(hex: "0B1220")
    /// Frontier gold — accents, focus, live equalizer
    static let gold = Color(hex: "F2B01E")
    /// Big-sky blue — secondary accent
    static let sky = Color(hex: "4FA3E3")
    /// Live red
    static let live = Color(hex: "E5484D")
    /// Card surfaces
    static let surface = Color.white.opacity(0.08)
    static let textSecondary = Color.white.opacity(0.65)

    /// Hero wash gradient tinted by the featured game's home school color.
    static func heroWash(_ base: Color) -> LinearGradient {
        LinearGradient(
            colors: [base.opacity(0.85), base.opacity(0.45), background],
            startPoint: .top,
            endPoint: .bottom
        )
    }
}

extension Color {
    init(hex: String) {
        var value: UInt64 = 0
        Scanner(string: hex.replacingOccurrences(of: "#", with: "")).scanHexInt64(&value)
        self.init(
            red: Double((value >> 16) & 0xFF) / 255,
            green: Double((value >> 8) & 0xFF) / 255,
            blue: Double(value & 0xFF) / 255
        )
    }
}

extension School {
    var color: Color { Color(hex: colorHex) }
    var secondaryColor: Color { Color(hex: secondaryHex) }
}

// MARK: - School monogram badge (stand-in for licensed logos)

struct SchoolBadge: View {
    let school: School
    var size: CGFloat = 72

    var body: some View {
        Group {
            if let logo = school.logoURL {
                AsyncImage(url: logo) { phase in
                    if let image = phase.image {
                        // Logos are drawn for light backgrounds (several are
                        // dark marks), so they sit on a white disc with a
                        // school-color ring.
                        ZStack {
                            Circle().fill(Color.white)
                            image.resizable()
                                .scaledToFit()
                                .padding(size * 0.15)
                            Circle().strokeBorder(school.color.opacity(0.9),
                                                  lineWidth: max(2, size / 26))
                        }
                    } else {
                        monogramBadge
                    }
                }
            } else {
                monogramBadge
            }
        }
        .frame(width: size, height: size)
    }

    private var monogramBadge: some View {
        ZStack {
            Circle()
                .fill(
                    LinearGradient(
                        colors: [school.color, school.color.opacity(0.65)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
            Circle()
                .strokeBorder(Color.white.opacity(0.25), lineWidth: max(1, size / 36))
            Text(school.abbreviation.prefix(4))
                .font(.system(size: size * 0.27, weight: .heavy, design: .rounded))
                .foregroundStyle(.white)
                .minimumScaleFactor(0.5)
                .padding(.horizontal, size * 0.1)
        }
    }
}

// MARK: - Live badge

struct LiveBadge: View {
    var compact = false

    var body: some View {
        HStack(spacing: 8) {
            Circle()
                .fill(.white)
                .frame(width: compact ? 8 : 10, height: compact ? 8 : 10)
            Text("LIVE")
                .font(.system(size: compact ? 20 : 24, weight: .heavy))
                .kerning(1.5)
        }
        .foregroundStyle(.white)
        .padding(.horizontal, compact ? 12 : 16)
        .padding(.vertical, compact ? 5 : 7)
        .background(FCTheme.live, in: RoundedRectangle(cornerRadius: 8))
    }
}
