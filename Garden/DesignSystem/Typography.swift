import SwiftUI

enum FontFamily {
    static func fredoka(_ size: CGFloat, _ weight: Font.Weight = .semibold, relativeTo style: Font.TextStyle) -> Font {
        .custom(weight == .medium ? "Fredoka-Medium" : "Fredoka-SemiBold", size: size, relativeTo: style)
    }

    static func nunito(_ size: CGFloat, _ weight: Font.Weight, relativeTo style: Font.TextStyle) -> Font {
        let name = switch weight {
        case .heavy, .black: "Nunito-ExtraBold"
        case .bold: "Nunito-Bold"
        case .semibold: "Nunito-SemiBold"
        default: "Nunito-Medium"
        }
        return .custom(name, size: size, relativeTo: style)
    }

    static func caveat(_ size: CGFloat, bold: Bool = false, relativeTo style: Font.TextStyle = .body) -> Font {
        .custom(bold ? "Caveat-Bold" : "Caveat-Regular", size: size, relativeTo: style)
    }
}

/// The type scale from §3.2. Nunito ExtraBold is `.heavy`.
extension Font {
    static let homeTitle = FontFamily.fredoka(30, relativeTo: .largeTitle)
    static let screenTitle = FontFamily.fredoka(26, relativeTo: .title)
    static let displayTitle = FontFamily.fredoka(30, relativeTo: .largeTitle)
    static let cardTitle = FontFamily.fredoka(22, relativeTo: .title2)
    static let buttonPrimary = FontFamily.fredoka(20, relativeTo: .title3)

    static let rowTitle = FontFamily.nunito(16, .heavy, relativeTo: .body)
    static let optionTitle = FontFamily.nunito(17, .heavy, relativeTo: .body)
    static let sectionTitle = FontFamily.nunito(16, .heavy, relativeTo: .headline)
    static let sectionTitleSmall = FontFamily.nunito(15, .heavy, relativeTo: .headline)
    static let label = FontFamily.nunito(15, .heavy, relativeTo: .subheadline)
    static let body16 = FontFamily.nunito(16, .medium, relativeTo: .body)
    static let subtitle = FontFamily.nunito(15, .medium, relativeTo: .subheadline)
    static let caption14 = FontFamily.nunito(14, .medium, relativeTo: .footnote)
    static let chip = FontFamily.nunito(14, .heavy, relativeTo: .footnote)
    static let moodChip = FontFamily.nunito(15, .bold, relativeTo: .subheadline)
    static let microBold = FontFamily.nunito(12, .heavy, relativeTo: .caption)
    static let micro = FontFamily.nunito(13, .medium, relativeTo: .caption)
    static let handwriting = FontFamily.caveat(27)
    static let signature = FontFamily.caveat(28, bold: true)
}

extension View {
    /// Applies a CSS-style line height (a multiple of the font size) as extra line spacing.
    func lineHeight(_ multiple: CGFloat, fontSize: CGFloat) -> some View {
        lineSpacing(max(0, fontSize * multiple - fontSize * 1.2))
    }
}
