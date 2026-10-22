import AVFoundation
import MediaPlayer
import UIKit

/// Soundscape playback (§7.5): one `AVAudioPlayerNode` per layer, positioned around the
/// listener by an `AVAudioEnvironmentNode` when spatial audio is on and headphones are in.
@MainActor
final class AudioEngine {
    static let shared = AudioEngine()

    enum RemoteCommand { case play, pause, toggle }

    private let engine = AVAudioEngine()
    private let environment = AVAudioEnvironmentNode()
    private var voices: [SoundLayer: Voice] = [:]
    private var buffers: [SoundLayer: AVAudioPCMBuffer] = [:]
    private var configured = false
    private var stopTask: Task<Void, Never>?

    /// The user setting; actual spatial rendering also needs headphones.
    var spatialEnabled = true { didSet { if spatialEnabled != oldValue { rebuildRouting() } } }
    private(set) var isPlaying = false
    private(set) var currentLayers: [MixLayer] = []

    /// Called for lock-screen controls, interruptions and unplugged headphones.
    var onRemoteCommand: ((RemoteCommand) -> Void)?

    private final class Voice {
        let layer: SoundLayer
        let player = AVAudioPlayerNode()
        let gain = AVAudioMixerNode()
        var volume: Float
        var fadeTask: Task<Void, Never>?
        init(layer: SoundLayer, volume: Float) { self.layer = layer; self.volume = volume }
    }

    // MARK: Session

    private func configureIfNeeded() {
        guard !configured else { return }
        configured = true
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playback, mode: .default, options: [])
        engine.attach(environment)
        engine.connect(environment, to: engine.mainMixerNode, format: nil)
        environment.renderingAlgorithm = .HRTFHQ
        environment.reverbParameters.enable = true
        environment.reverbParameters.loadFactoryReverbPreset(.mediumRoom)
        environment.reverbParameters.level = -18
        environment.listenerPosition = AVAudio3DPoint(x: 0, y: 0, z: 0)

        let center = NotificationCenter.default
        center.addObserver(forName: AVAudioSession.interruptionNotification, object: session, queue: .main) { note in
            let type = (note.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt).flatMap(AVAudioSession.InterruptionType.init)
            let resume = ((note.userInfo?[AVAudioSessionInterruptionOptionKey] as? UInt) ?? 0)
                & AVAudioSession.InterruptionOptions.shouldResume.rawValue != 0
            MainActor.assumeIsolated {
                switch type {
                case .began: AudioEngine.shared.onRemoteCommand?(.pause)
                case .ended: if resume { AudioEngine.shared.onRemoteCommand?(.play) }
                default: break
                }
            }
        }
        center.addObserver(forName: AVAudioSession.routeChangeNotification, object: session, queue: .main) { note in
            let reason = (note.userInfo?[AVAudioSessionRouteChangeReasonKey] as? UInt)
                .flatMap(AVAudioSession.RouteChangeReason.init)
            MainActor.assumeIsolated {
                // Pause when headphones are unplugged; re-route for spatial either way.
                if reason == .oldDeviceUnavailable { AudioEngine.shared.onRemoteCommand?(.pause) }
                AudioEngine.shared.rebuildRouting()
            }
        }
        center.addObserver(forName: .AVAudioEngineConfigurationChange, object: engine, queue: .main) { _ in
            MainActor.assumeIsolated { AudioEngine.shared.restartAfterConfigurationChange() }
        }
        configureRemoteCommands()
    }

    private var headphonesConnected: Bool {
        let wired: Set<AVAudioSession.Port> = [.headphones, .bluetoothA2DP, .bluetoothLE, .bluetoothHFP, .usbAudio]
        return AVAudioSession.sharedInstance().currentRoute.outputs.contains { wired.contains($0.portType) }
    }

    private var spatialActive: Bool { spatialEnabled && headphonesConnected }

    // MARK: Playback

    /// Crossfades to a new set of layers (volumes 0–100) over `crossfade` seconds.
    func play(_ layers: [MixLayer], crossfade: TimeInterval = 2) async {
        configureIfNeeded()
        cancelScheduledStop()
        try? AVAudioSession.sharedInstance().setActive(true)
        for layer in layers where buffers[layer.layer] == nil {
            buffers[layer.layer] = await Self.loadBuffer(layer.layer)
        }
        startEngine()
        let wanted = Dictionary(layers.map { ($0.layer, $0) }, uniquingKeysWith: { a, _ in a })
        for (layer, voice) in voices where wanted[layer] == nil {
            fade(voice, to: 0, over: crossfade, thenRemove: true)
        }
        for item in layers {
            let target = Float(item.volume / 100)
            if let voice = voices[item.layer] {
                voice.volume = target
                fade(voice, to: target, over: crossfade)
                if !voice.player.isPlaying { voice.player.play() }
            } else if let buffer = buffers[item.layer] {
                let voice = Voice(layer: item.layer, volume: target)
                attach(voice, buffer: buffer)
                voices[item.layer] = voice
                voice.gain.outputVolume = 0
                voice.player.play()
                fade(voice, to: target, over: crossfade)
            }
        }
        currentLayers = layers
        isPlaying = true
    }

    /// Live volume change (the mixer sliders), 0–100.
    func setVolume(_ volume: Double, for layer: SoundLayer) {
        guard let voice = voices[layer] else { return }
        voice.volume = Float(volume / 100)
        voice.fadeTask?.cancel()
        voice.gain.outputVolume = voice.volume
        if let i = currentLayers.firstIndex(where: { $0.layer == layer }) { currentLayers[i].volume = volume }
    }

    func pause() {
        guard isPlaying else { return }
        voices.values.forEach { $0.player.pause() }
        engine.pause()
        isPlaying = false
        updateNowPlayingRate()
    }

    func resume() {
        guard !isPlaying, !voices.isEmpty else { return }
        startEngine()
        voices.values.forEach { $0.player.play() }
        isPlaying = true
        updateNowPlayingRate()
    }

    /// Fades everything out and stops.
    func stop(fade duration: TimeInterval = 2) {
        cancelScheduledStop()
        for voice in voices.values { fade(voice, to: 0, over: duration, thenRemove: true) }
        currentLayers = []
        Task {
            try? await Task.sleep(for: .seconds(duration + 0.1))
            if voices.isEmpty {
                engine.stop()
                isPlaying = false
                try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
                clearNowPlaying()
            }
        }
    }

    /// Plays on until `seconds` from now, fading out over the final 10 s (session end or sleep timer).
    func scheduleStop(after seconds: TimeInterval) {
        cancelScheduledStop()
        stopTask = Task { [weak self] in
            let fade = min(10, max(0.5, seconds))
            try? await Task.sleep(for: .seconds(max(0, seconds - fade)))
            guard !Task.isCancelled else { return }
            self?.stop(fade: fade)
        }
    }

    func cancelScheduledStop() {
        stopTask?.cancel()
        stopTask = nil
    }

    // MARK: Graph

    private func startEngine() {
        guard !engine.isRunning else { return }
        engine.prepare()
        do { try engine.start() } catch { print("Audio engine failed to start: \(error)") }
    }

    private func attach(_ voice: Voice, buffer: AVAudioPCMBuffer) {
        engine.attach(voice.player)
        engine.attach(voice.gain)
        engine.connect(voice.player, to: voice.gain, format: buffer.format)
        route(voice)
        voice.player.scheduleBuffer(buffer, at: nil, options: .loops)
    }

    /// Mono into the environment node when spatial, otherwise straight to the main mixer.
    private func route(_ voice: Voice) {
        engine.disconnectNodeOutput(voice.gain)
        if spatialActive {
            let mono = AVAudioFormat(standardFormatWithSampleRate: PlaceholderSynth.sampleRate, channels: 1)
            engine.connect(voice.gain, to: environment, format: mono)
            voice.gain.renderingAlgorithm = .HRTFHQ
            voice.gain.position = Self.position(for: voice.layer)
            voice.gain.reverbBlend = 0.25
        } else {
            engine.connect(voice.gain, to: engine.mainMixerNode, format: nil)
        }
    }

    private func rebuildRouting() {
        guard configured else { return }
        voices.values.forEach(route)
    }

    private func restartAfterConfigurationChange() {
        guard isPlaying else { return }
        rebuildRouting()
        startEngine()
        voices.values.forEach { $0.player.play() }
    }

    /// Fixed places around the listener (x right, y up, z towards the listener's back).
    static func position(for layer: SoundLayer) -> AVAudio3DPoint {
        switch layer {
        case .rain: AVAudio3DPoint(x: 0, y: 2.5, z: -0.5)
        case .fire: AVAudio3DPoint(x: -1.4, y: -0.3, z: -1.4)
        case .forest: AVAudio3DPoint(x: 2.2, y: 0.6, z: -2.2)
        case .ocean: AVAudio3DPoint(x: 0, y: 0, z: -4)
        case .leaves: AVAudio3DPoint(x: 1.2, y: -0.8, z: 0.4)
        case .crickets: AVAudio3DPoint(x: -3, y: 0.2, z: 1.5)
        case .purr, .snoring: AVAudio3DPoint(x: 0.3, y: -0.4, z: -0.6)
        case .wind: AVAudio3DPoint(x: 3, y: 1.5, z: 0)
        }
    }

    private func fade(_ voice: Voice, to target: Float, over duration: TimeInterval, thenRemove: Bool = false) {
        voice.fadeTask?.cancel()
        let start = voice.gain.outputVolume
        voice.fadeTask = Task { [weak self] in
            let steps = max(1, Int(duration / 0.05))
            for i in 1...steps {
                try? await Task.sleep(for: .milliseconds(50))
                if Task.isCancelled { return }
                let f = Float(i) / Float(steps)
                voice.gain.outputVolume = start + (target - start) * f
            }
            if thenRemove { self?.remove(voice) }
        }
    }

    private func remove(_ voice: Voice) {
        guard voices[voice.layer] === voice else { return }
        voice.player.stop()
        engine.detach(voice.player)
        engine.detach(voice.gain)
        voices[voice.layer] = nil
    }

    // MARK: Buffers

    /// The bundled loop if present (downmixed to mono), else a generated placeholder.
    private static func loadBuffer(_ layer: SoundLayer) async -> AVAudioPCMBuffer? {
        let samples: [Float] = await Task.detached(priority: .userInitiated) {
            if let url = SoundCatalog.url(for: layer), let mono = Self.readMono(url) { return mono }
            return PlaceholderSynth.render(layer)
        }.value
        guard let format = AVAudioFormat(standardFormatWithSampleRate: PlaceholderSynth.sampleRate, channels: 1),
              let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(samples.count))
        else { return nil }
        buffer.frameLength = AVAudioFrameCount(samples.count)
        samples.withUnsafeBufferPointer { src in
            buffer.floatChannelData![0].update(from: src.baseAddress!, count: samples.count)
        }
        return buffer
    }

    /// Reads a file, resamples to 44.1 kHz and averages the channels into mono.
    nonisolated private static func readMono(_ url: URL) -> [Float]? {
        guard let file = try? AVAudioFile(forReading: url),
              let target = AVAudioFormat(standardFormatWithSampleRate: PlaceholderSynth.sampleRate, channels: 1),
              let converter = AVAudioConverter(from: file.processingFormat, to: target),
              let input = AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: AVAudioFrameCount(file.length)),
              (try? file.read(into: input)) != nil
        else { return nil }
        converter.downmix = true
        let ratio = PlaceholderSynth.sampleRate / file.processingFormat.sampleRate
        guard let output = AVAudioPCMBuffer(pcmFormat: target,
                                            frameCapacity: AVAudioFrameCount(Double(input.frameLength) * ratio) + 1024)
        else { return nil }
        // The input block runs synchronously inside `convert`.
        nonisolated(unsafe) var delivered = false
        nonisolated(unsafe) let source = input
        var error: NSError?
        converter.convert(to: output, error: &error) { _, status in
            if delivered { status.pointee = .endOfStream; return nil }
            delivered = true
            status.pointee = .haveData
            return source
        }
        guard error == nil, let data = output.floatChannelData else { return nil }
        return Array(UnsafeBufferPointer(start: data[0], count: Int(output.frameLength)))
    }

    // MARK: Now Playing

    func updateNowPlaying(title: String, artwork: UIImage?, elapsed: TimeInterval, duration: TimeInterval) {
        var info: [String: Any] = [
            MPMediaItemPropertyTitle: title,
            MPMediaItemPropertyArtist: "RimySpace",
            MPMediaItemPropertyPlaybackDuration: duration,
            MPNowPlayingInfoPropertyElapsedPlaybackTime: elapsed,
            MPNowPlayingInfoPropertyPlaybackRate: isPlaying ? 1.0 : 0.0,
        ]
        if let artwork { info[MPMediaItemPropertyArtwork] = Self.artwork(artwork) }
        MPNowPlayingInfoCenter.default().nowPlayingInfo = info
    }

    /// MediaPlayer asks for the image on its own queue, so the closure must not be main-actor isolated.
    nonisolated private static func artwork(_ image: UIImage) -> MPMediaItemArtwork {
        MPMediaItemArtwork(boundsSize: image.size) { @Sendable _ in image }
    }

    private func updateNowPlayingRate() {
        guard var info = MPNowPlayingInfoCenter.default().nowPlayingInfo else { return }
        info[MPNowPlayingInfoPropertyPlaybackRate] = isPlaying ? 1.0 : 0.0
        MPNowPlayingInfoCenter.default().nowPlayingInfo = info
    }

    func clearNowPlaying() {
        MPNowPlayingInfoCenter.default().nowPlayingInfo = nil
    }

    private func configureRemoteCommands() {
        let commands = MPRemoteCommandCenter.shared()
        commands.playCommand.addTarget { _ in
            MainActor.assumeIsolated { AudioEngine.shared.onRemoteCommand?(.play) }
            return .success
        }
        commands.pauseCommand.addTarget { _ in
            MainActor.assumeIsolated { AudioEngine.shared.onRemoteCommand?(.pause) }
            return .success
        }
        commands.togglePlayPauseCommand.addTarget { _ in
            MainActor.assumeIsolated { AudioEngine.shared.onRemoteCommand?(.toggle) }
            return .success
        }
        [commands.nextTrackCommand, commands.previousTrackCommand, commands.skipForwardCommand,
         commands.skipBackwardCommand, commands.changePlaybackPositionCommand].forEach { $0.isEnabled = false }
    }
}

/// The expected loop files (§7.5): `Resources/Audio/{layerId}.m4a`.
enum SoundCatalog {
    static func filename(for layer: SoundLayer) -> String { "\(layer.rawValue).m4a" }

    nonisolated static func url(for layer: SoundLayer) -> URL? {
        Bundle.main.url(forResource: layer.rawValue, withExtension: "m4a")
    }

    static var missing: [SoundLayer] { SoundLayer.allCases.filter { url(for: $0) == nil } }
}

extension SoundChoice {
    /// A preset plays one layer at volume 0.8; a mix plays its saved layers.
    func layers(mixes: [SoundMix]) -> [MixLayer] {
        switch self {
        case .preset(let layer): [MixLayer(layer: layer, volume: 80)]
        case .mix(let id): mixes.first { $0.id == id }?.layers ?? []
        }
    }
}
