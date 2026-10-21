import SwiftUI

struct PlayerView: View {
    @Environment(AppState.self) private var app
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var model: PlayerModel
    @State private var confirmEnd = false
    @State private var showSleepTimer = false
    @State private var showSounds = false

    var onFinish: (PlayerModel) -> Void = { _ in }
    var onEnd: (PlayerModel) -> Void = { _ in }

    init(config: SessionConfig, onFinish: @escaping (PlayerModel) -> Void = { _ in },
         onEnd: @escaping (PlayerModel) -> Void = { _ in }) {
        _model = State(initialValue: PlayerModel(config: config))
        self.onFinish = onFinish
        self.onEnd = onEnd
    }

    var body: some View {
        VStack(spacing: 24) {
            topBar
            VStack(spacing: 28) {
                BreathingCircle(appearance: app.companion, scale: model.breathScale, reduceMotion: reduceMotion)
                VStack(spacing: 6) {
                    Text(model.phase.prompt).font(.displayTitle).foregroundStyle(Color.cream)
                        .contentTransition(.opacity)
                        .animation(.easeInOut(duration: 0.4), value: model.phase)
                        .accessibilityAddTraits(.updatesFrequently)
                    Text(Copy.breathesWithYou(app.companion.species)).font(.subtitle).foregroundStyle(Color.nightText)
                }
            }
            .frame(maxHeight: .infinity)
            progress
            controls
        }
        .padding(.top, Spacing.screenTop - 47)
        .padding(.horizontal, Spacing.screenSide)
        .padding(.bottom, max(0, Spacing.playerBottom - 34))
        .background(Color.night.ignoresSafeArea())
        .sensoryFeedback(.impact(weight: .light, intensity: 0.6), trigger: model.phase) { _, _ in app.settings.haptics }
        .onAppear {
            UIApplication.shared.isIdleTimerDisabled = true
            model.start()
        }
        .onDisappear {
            UIApplication.shared.isIdleTimerDisabled = false
            model.stop()
        }
        .onChange(of: model.isFinished) { _, finished in
            if finished { onFinish(model) }
        }
        .confirmationDialog("End this session?", isPresented: $confirmEnd, titleVisibility: .visible) {
            Button("End session", role: .destructive) { onEnd(model) }
            Button("Keep going", role: .cancel) {}
        } message: {
            Text(model.counts ? "You're past halfway, so this one still counts." : "Sessions count once you're past halfway.")
        }
        .confirmationDialog("Sleep timer", isPresented: $showSleepTimer, titleVisibility: .visible) {
            ForEach(UserSettings.sleepTimerOptions, id: \.self) { minutes in
                Button(minutes == 0 ? "Off" : "\(minutes) min") { app.settings.sleepTimerMinutes = minutes }
            }
        }
        .preferredColorScheme(.dark)
    }

    private var topBar: some View {
        HStack(spacing: 12) {
            CircleIconButton(icon: .close, label: "End session", iconSize: 20, fill: .nightRaised, tint: .cream) {
                confirmEnd = true
            }
            Text("\(model.config.type.title) · \(app.soundName(model.config.sound))")
                .font(FontFamily.nunito(15, .bold, relativeTo: .subheadline))
                .foregroundStyle(Color.nightText)
                .lineLimit(1)
                .frame(maxWidth: .infinity)
            Color.clear.frame(width: 44, height: 44)
        }
    }

    private var progress: some View {
        VStack(spacing: 8) {
            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.nightTrack)
                    Capsule().fill(Color.glow).frame(width: proxy.size.width * model.progress)
                }
            }
            .frame(height: 6)
            HStack {
                Text(TimeText.clock(model.elapsed))
                Spacer()
                Text("\(TimeText.clock(model.remaining)) left")
            }
            .font(FontFamily.nunito(13, .bold, relativeTo: .caption))
            .foregroundStyle(Color.nightText)
            .monospacedDigit()
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Progress")
        .accessibilityValue("\(TimeText.clock(model.elapsed)) elapsed, \(TimeText.clock(model.remaining)) left")
    }

    private var controls: some View {
        HStack(spacing: 28) {
            CircleIconButton(icon: .sounds, label: "Change sound", size: 52, fill: .nightRaised, tint: .cream) {
                showSounds = true
            }
            Button { model.togglePause() } label: {
                IconView(icon: model.isPaused ? .play : .pause, size: 30)
                    .foregroundStyle(Color.night)
                    .frame(width: 80, height: 80)
                    .background(Color.peach, in: Circle())
                    .contentShape(Circle())
            }
            .buttonStyle(.pressable)
            .accessibilityLabel(model.isPaused ? "Play" : "Pause")
            CircleIconButton(icon: .sleep, label: "Sleep timer, \(app.settings.sleepTimerText)", size: 52,
                             fill: .nightRaised, tint: .cream) {
                showSleepTimer = true
            }
        }
    }
}
