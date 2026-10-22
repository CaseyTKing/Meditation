import SwiftUI

extension Color {
    /// Creates a colour from `#RRGGBB` or `RRGGBB`.
    init(hex: String) {
        let s = hex.trimmingCharacters(in: CharacterSet(charactersIn: "#"))
        let v = UInt32(s, radix: 16) ?? 0
        self.init(.sRGB,
                  red: Double((v >> 16) & 0xFF) / 255,
                  green: Double((v >> 8) & 0xFF) / 255,
                  blue: Double(v & 0xFF) / 255)
    }

    static let cream = Color(hex: "#FBF5EE")
    static let ink = Color(hex: "#3B2A20")
    static let inkMuted = Color(hex: "#6B5446")
    static let clay = Color(hex: "#8C3B2B")
    static let sand = Color(hex: "#F1E6DA")
    static let line = Color(hex: "#EADFD2")
    static let lineStrong = Color(hex: "#D9C7B4")
    static let card = Color(hex: "#FFFFFF")
    static let peach = Color(hex: "#F4D8C2")
    static let night = Color(hex: "#2E2420")
    static let nightRaised = Color(hex: "#43352F")
    static let nightTrack = Color(hex: "#4A3A33")
    static let nightText = Color(hex: "#CDBBA9")
    static let glow = Color(hex: "#F6B98A")
    static let placeholder = Color(hex: "#A8968A")
    static let paper = Color(hex: "#FFFDF8")
    static let seedGreen = Color(hex: "#6B8F4E")
    static let successBg = Color(hex: "#E4EDD8")
    static let successText = Color(hex: "#3E5A2B")
    static let sliderTrack = Color(hex: "#E6DAD0")

    // Icon-tile tints used across screens.
    static let lavender = Color(hex: "#E3DDEB")
    static let sage = Color(hex: "#DDE7CF")
    static let rainTile = Color(hex: "#DCE6EE")
    static let oceanTile = Color(hex: "#CFE6F2")
    static let leavesTile = Color(hex: "#F2DCC4")
}

/// The seasonal colour set from `Main.dc.html`.
struct SeasonPalette: Equatable, Sendable {
    var sky, sun, hillFar, ground, leaf, leafDark, trunk, decor, particle, accent, cushion: Color
}

/// The four wax-seal colours, also offered as companion accessory colours.
enum SealColor: String, CaseIterable, Codable, Identifiable, Sendable {
    case clay, sage, sky, blush

    var id: String { rawValue }

    var hex: String {
        switch self {
        case .clay: "#8C3B2B"
        case .sage: "#5E8C61"
        case .sky: "#3D5A80"
        case .blush: "#E08FA5"
        }
    }

    var color: Color { Color(hex: hex) }

    var label: String {
        switch self {
        case .clay: "Clay"
        case .sage: "Sage"
        case .sky: "Sky"
        case .blush: "Blush"
        }
    }
}
