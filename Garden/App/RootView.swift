import SwiftUI

struct RootView: View {
    @Environment(AppState.self) private var app

    var body: some View {
        @Bindable var app = app
        NavigationStack(path: $app.path) {
            GardenView()
                .navigationDestination(for: Route.self) { route in
                    destination(route)
                }
        }
        .tint(.clay)
        .environment(\.season, app.season)
        .fullScreenCover(isPresented: Binding(get: { !app.hasOnboarded }, set: { _ in })) {
            WelcomeView().environment(\.season, app.season)
        }
        .fullScreenCover(item: $app.activeSession) { config in
            PlayerView(config: config) { model in
                finish(model)
            } onEnd: { model in
                finish(model)
            }
            .environment(\.season, app.season)
        }
        .fullScreenCover(isPresented: Binding(get: { app.completedSession != nil },
                                              set: { if !$0 { app.completedSession = nil } })) {
            if let result = app.completedSession {
                CompleteView(result: result, onPlant: {
                    app.completedSession = nil
                    app.path = [.decorate]
                }, onHome: {
                    app.completedSession = nil
                    app.path = []
                })
                .environment(\.season, app.season)
            }
        }
        .sheet(item: $app.openLetter) { letter in
            LetterView(letter: letter) {
                if let i = app.letters.firstIndex(where: { $0.id == letter.id }) { app.letters[i].heartedAt = .now }
            } onKeep: {
                if let i = app.letters.firstIndex(where: { $0.id == letter.id }),
                   app.letters[i].readAt == nil { app.letters[i].readAt = .now }
                app.openLetter = nil
            }
            .environment(\.season, app.season)
        }
        .overlay(alignment: .top) { toast }
    }

    @ViewBuilder
    private func destination(_ route: Route) -> some View {
        switch route {
        case .picker: SessionPickerView()
        case .sounds(let pickerMode): SoundsView(pickerMode: pickerMode)
        case .mixer(let id): MixerView(editing: id)
        case .decorate: DecorateView()
        case .mailbox: MailboxView()
        case .sendLetter: SendLetterView()
        case .sentLetters: SentLettersView()
        case .settings: SettingsView()
        case .companion: CompanionScreen()
        case .pairing: PairingView()
        case .about: AboutView()
        }
    }

    private func finish(_ model: PlayerModel) {
        model.stop()
        app.activeSession = nil
        guard model.counts else { return }
        app.completedSession = SessionResult(config: model.config, completedSeconds: Int(model.elapsed),
                                             seedsEarned: 3)
    }

    @ViewBuilder private var toast: some View {
        if let message = app.toast {
            Text(message)
                .font(.label)
                .foregroundStyle(Color.cream)
                .padding(.vertical, 12)
                .padding(.horizontal, 18)
                .background(Color.ink, in: Capsule())
                .padding(.top, 8)
                .transition(.move(edge: .top).combined(with: .opacity))
                .accessibilityAddTraits(.updatesFrequently)
        }
    }
}
