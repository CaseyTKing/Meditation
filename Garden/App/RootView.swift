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
                CompleteView(result: result, onMood: { mood in
                    app.setMood(mood, for: result.config.id)
                }, onPlant: {
                    app.completedSession = nil
                    app.path = [.decorate]
                }, onHome: {
                    app.completedSession = nil
                    app.path = []
                })
                .environment(\.season, app.season)
            }
        }
        #if LETTERS
        .sheet(item: $app.openLetter, onDismiss: markOpenedRead) { letter in
            LetterView(letter: letter) {
                app.letterService.sendHeart(letter.id)
            } onKeep: {
                app.openLetter = nil
            }
            .environment(\.season, app.season)
        }
        #endif
        .overlay(alignment: .top) { toast }
        #if LETTERS
        .onChange(of: app.openLetter?.id) { _, id in if let id { lastOpened = id } }
        #endif
    }

    @ViewBuilder
    private func destination(_ route: Route) -> some View {
        switch route {
        case .picker: SessionPickerView()
        case .sounds(let pickerMode): SoundsView(pickerMode: pickerMode)
        case .mixer(let id): MixerView(editing: id)
        case .decorate: DecorateView()
        #if LETTERS
        case .mailbox: MailboxView()
        case .sendLetter: SendLetterView { try await app.letterService.send($0) }
        case .sentLetters: SentLettersView()
        case .pairing: PairingView()
        #endif
        case .settings: SettingsView()
        case .companion: CompanionScreen()
        case .about: AboutView()
        }
    }

    #if LETTERS
    @State private var lastOpened: UUID?

    /// Closing the letter, however it's closed, marks it read.
    private func markOpenedRead() {
        if let id = lastOpened { app.letterService.markRead(id) }
    }
    #endif

    private func finish(_ model: PlayerModel) {
        model.stop()
        app.activeSession = nil
        app.completedSession = app.recordSession(model.config, completedSeconds: Int(model.elapsed))
        #if LETTERS
        // "After her next session" letters arrive now.
        if app.completedSession != nil, !app.letterService.sessionCompleted().isEmpty {
            Task {
                try? await Task.sleep(for: .seconds(1))
                app.show("A letter just arrived in the mailbox 💌")
            }
        }
        #endif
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
