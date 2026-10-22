#if LETTERS // Letters are archived for now: see README, "Bringing letters back".
@preconcurrency import CloudKit
import SwiftUI

/// Settings → Pair with your partner (§7.6).
struct PairingView: View {
    @Environment(AppState.self) private var app
    @State private var sharing: SharePresentation?
    @State private var working = false
    @State private var error: String?

    struct SharePresentation: Identifiable {
        let id = UUID()
        let share: CKShare
        let container: CKContainer
    }

    var body: some View {
        @Bindable var app = app
        ScreenScroll {
            VStack(alignment: .leading, spacing: 18) {
                ScreenHeader(title: "Pair with your partner")
                Text(explainer).font(.body16).lineHeight(1.45, fontSize: 16).foregroundStyle(Color.ink)
                if let error {
                    Text(error).font(.caption14).foregroundStyle(Color.clay)
                }
                if app.settings.role != .listener {
                    PrimaryButton(title: working ? "Setting up…" : (app.settings.role == .writer ? "Invite her again" : "I'm writing letters")) {
                        becomeWriter()
                    }
                    .disabled(working)
                }
                if app.settings.role == .writer {
                    SecondaryButton(title: "Sent letters") { app.path.append(.sentLetters) }
                }
                #if DEBUG
                ToggleRow(title: "Simulate partner",
                          subtitle: "Debug only: letters stay on this device so you can test the whole flow",
                          isOn: $app.simulatePartner)
                #endif
            }
            .screenPadding()
        }
        .sheet(item: $sharing) { s in
            CloudSharingView(share: s.share, container: s.container)
                .ignoresSafeArea()
        }
    }

    private var explainer: String {
        switch app.settings.role {
        case .unpaired:
            "One of you writes letters, the other finds them in the garden mailbox. If you're the one writing, tap below and send her the invitation in Messages. When she opens it on her iPhone, you're paired."
        case .listener:
            "You're paired. Letters will arrive in your mailbox."
        case .writer:
            "You're the writer. Hold the mailbox in the garden for a moment to write a letter. She'll need to open your invitation once to pair."
        }
    }

    private func becomeWriter() {
        error = nil
        #if DEBUG
        if app.simulatePartner {
            app.settings.role = .writer
            app.show("You're the writer (simulated)")
            return
        }
        #endif
        working = true
        Task {
            defer { working = false }
            let cloud = CloudLetters()
            guard await cloud.accountAvailable() else {
                error = "Sign in to iCloud in Settings first."
                return
            }
            do {
                let share = try await cloud.becomeWriter()
                app.settings.role = .writer
                sharing = SharePresentation(share: share, container: cloud.cloudContainer)
            } catch {
                self.error = "Couldn't set up sharing: \(error.localizedDescription)"
            }
        }
    }
}

/// Wraps `UICloudSharingController` to invite the listener (read and write access).
struct CloudSharingView: UIViewControllerRepresentable {
    let share: CKShare
    let container: CKContainer

    func makeUIViewController(context: Context) -> UICloudSharingController {
        let controller = UICloudSharingController(share: share, container: container)
        controller.availablePermissions = [.allowPrivate, .allowReadWrite]
        controller.modalPresentationStyle = .formSheet
        return controller
    }

    func updateUIViewController(_ controller: UICloudSharingController, context: Context) {}
}
#endif
