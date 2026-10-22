import SwiftUI

enum Spacing {
    static let screenTop: CGFloat = 56
    static let screenSide: CGFloat = 20
    static let welcomeSide: CGFloat = 24
    static let screenBottom: CGFloat = 28
    static let playerBottom: CGFloat = 36
}

enum Radius {
    static let primaryButton: CGFloat = 30
    static let secondaryButton: CGFloat = 26
    static let row: CGFloat = 20
    static let card: CGFloat = 22
    static let panel: CGFloat = 28
    static let input: CGFloat = 18
    static let iconTile: CGFloat = 14
}

extension View {
    /// The standard screen padding from §3.3, applied inside the safe area.
    /// The 56 pt top in the mock includes the status bar, so we keep the
    /// difference above the safe area.
    func screenPadding(side: CGFloat = Spacing.screenSide, bottom: CGFloat = Spacing.screenBottom) -> some View {
        padding(.top, Spacing.screenTop - 47)
            .padding(.horizontal, side)
            .padding(.bottom, max(0, bottom - 34))
    }

    /// 1 pt card border with the given radius.
    func cardBorder(_ radius: CGFloat, color: Color = .line, width: CGFloat = 1) -> some View {
        overlay(RoundedRectangle(cornerRadius: radius, style: .continuous).strokeBorder(color, lineWidth: width))
    }
}
