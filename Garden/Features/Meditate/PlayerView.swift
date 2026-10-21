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
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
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
            model.sleepTimerMinutes = app.settings.sleepTimerMinutes
            model.onEvent = { [weak model] event in
                guard let model else { return }
                handle(event, model: model)
            }
            AudioEngine.shared.onRemoteCommand = { [weak model] command in
                guard let model else { return }
                switch command {
                case .play: if model.isPaused { model.togglePause() }
                case .pause: if !model.isPaused { model.togglePause() }
                case .toggle: model.togglePause()
                }
            }
            model.start()
        }
        .onDisappear {
            UIApplication.shared.isIdleTimerDisabled = false
            model.stop()
            AudioEngine.shared.onRemoteCommand = nil
        }
        .onChange(of: app.settings.sleepTimerMinutes) { _, minutes in
            model.sleepTimerMinutes = minutes
            scheduleAudioStop()
        }
        .sheet(isPresented: $showSounds) {
            SoundQuickPicker(selection: model.sound) { choice in
                model.sound = choice
                app.settings.lastSound = choice
                showSounds = false
                Task {
                    await AudioEngine.shared.play(choice.layers(mixes: app.mixes), crossfade: 2)
                    scheduleAudioStop()
                    updateNowPlaying()
                }
            }
            .presentationDetents([.medium])
            .preferredColorScheme(.light)
        }
        .onChange(of: model.isFinished) { _, finished in
            if finished { onFinish(model) }
        }
        .confirmationDialog("End this session?", isPresented: $confirmEnd, titleVisibility: .visible) {
            Button("End session", role: .destructive) {
                AudioEngine.shared.stop(fade: 2)
                onEnd(model)
            }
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

    // MARK: Audio

    private func handle(_ event: PlayerModel.Event, model: PlayerModel) {
        let audio = AudioEngine.shared
        switch event {
        case .started:
            audio.spatialEnabled = app.settings.spatialAudio
            Task {
                await audio.play(model.sound.layers(mixes: app.mixes), crossfade: 2)
                scheduleAudioStop()
                updateNowPlaying()
            }
        case .paused:
            audio.cancelScheduledStop()
            audio.pause()
            updateNowPlaying()
        case .resumed:
            audio.resume()
            scheduleAudioStop()
            updateNowPlaying()
        case .finished:
            // A longer sleep timer keeps the soundscape going after the session; the
            // scheduled stop fades it out when the timer runs out.
            if model.audioStopsAt <= model.elapsed + 0.5 { audio.stop(fade: 1) }
        case .phaseChanged:
            break
        }
    }

    /// The soundscape fades over its final 10 s, at the session end or when the sleep timer runs out.
    private func scheduleAudioStop() {
        guard !model.isPaused else { return }
        AudioEngine.shared.scheduleStop(after: model.audioStopsAt - model.elapsed)
    }

    private func updateNowPlaying() {
        let art = ImageRenderer(content:
            Circle().fill(Color.peach)
                .overlay { CompanionView(appearance: app.companion, pose: .sleeping).padding(36) }
                .frame(width: 300, height: 300)
                .environment(\.season, app.season))
        art.scale = 2
        AudioEngine.shared.updateNowPlaying(title: "\(app.soundName(model.sound)) · \(model.config.type.title)",
                                            artwork: art.uiImage, elapsed: model.elapsed, duration: model.duration)
    }

    private var topBar: some View {
        HStack(spacing: 12) {
            CircleIconButton(icon: .close, label: "End session", iconSize: 20, fill: .nightRaised, tint: .cream) {
                confirmEnd = true
            }
            Text("\(model.config.type.title) · \(app.soundName(model.sound))")
                .font(FontFamily.nunito(15, .bold, relativeTo: .subheadline))
                .foregroundStyle(Color.nightText)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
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

/// Change the sound mid-session: presets and saved mixes.
struct SoundQuickPicker: View {
    @Environment(AppState.self) private var app
    var selection: SoundChoice
    var onPick: (SoundChoice) -> Void

    var body: some View {
        NavigationStack {
            List {
                Section("Presets") {
                    ForEach(SoundLayer.presets) { layer in row(.preset(layer), title: layer.presetTitle, icon: layer.icon) }
                }
                if !app.mixes.isEmpty {
                    Section("Your mixes") {
                        ForEach(app.mixes) { mix in row(.mix(mix.id), title: mix.name, icon: .sounds) }
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(Color.cream)
            .navigationTitle("Sound")
            .navigationBarTitleDisplayMode(.inline)
        }
        .tint(.clay)
    }

    private func row(_ choice: SoundChoice, title: String, icon: Icon) -> some View {
        Button { onPick(choice) } label: {
            HStack(spacing: 12) {
                IconView(icon: icon, size: 22)
                Text(title).font(.rowTitle)
                Spacer()
                if choice == selection { Image(systemName: "checkmark").foregroundStyle(Color.clay) }
            }
            .foregroundStyle(Color.ink)
        }
        .listRowBackground(Color.card)
        .accessibilityAddTraits(choice == selection ? .isSelected : [])
    }
}
