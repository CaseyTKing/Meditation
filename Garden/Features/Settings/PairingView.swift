import SwiftUI

/// Settings → Pair with your partner (§7.6). CloudKit sharing is wired up in Phase 8.
struct PairingView: View {
    @Environment(AppState.self) private var app

    var body: some View {
        ScreenScroll {
            VStack(alignment: .leading, spacing: 18) {
                ScreenHeader(title: "Pair with your partner")
                Text(explainer).font(.body16).lineHeight(1.45, fontSize: 16).foregroundStyle(Color.ink)
                if app.settings.role != .writer {
                    PrimaryButton(title: "I'm writing letters") { app.settings.role = .writer }
                }
            }
            .screenPadding()
        }
    }

    private var explainer: String {
        switch app.settings.role {
        case .unpaired: "One of you writes letters, the other finds them in the garden mailbox. If you're the one writing, tap below to send an invitation."
        case .listener: "You're paired. Letters will arrive in your mailbox."
        case .writer: "You're the writer. Hold the mailbox in the garden for a moment to write a letter."
        }
    }
}
