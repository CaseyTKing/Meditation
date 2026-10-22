import Foundation
import Observation

/// Session timing and the breath cycle. Audio is driven through `onEvent`.
@MainActor
@Observable
final class PlayerModel {
    enum Event { case started, paused, resumed, phaseChanged, finished }

    let config: SessionConfig
    /// The sound can change mid-session.
    var sound: SoundChoice
    /// Counts from the session start; 0 = off. A shorter timer ends the session early.
    var sleepTimerMinutes: Int
    private(set) var elapsed: TimeInterval = 0
    private(set) var isPaused = false
    private(set) var isFinished = false
    private(set) var phase: BreathPhase = .inhale
    /// 0.92…1.0, the breathing circle's scale.
    private(set) var breathScale: Double = 0.92

    @ObservationIgnored var onEvent: ((Event) -> Void)?
    @ObservationIgnored private var ticker: Task<Void, Never>?
    @ObservationIgnored private var lastTick: Date?

    init(config: SessionConfig, sleepTimerMinutes: Int = 0) {
        self.config = config
        self.sound = config.sound
        self.sleepTimerMinutes = sleepTimerMinutes
        update()
    }

    var duration: TimeInterval { TimeInterval(config.minutes * 60) }
    var remaining: TimeInterval { max(0, duration - elapsed) }
    var progress: Double { min(1, elapsed / duration) }
    /// More than half done counts (§7.2).
    var counts: Bool { elapsed >= duration / 2 }

    private var sleepTimer: TimeInterval? { sleepTimerMinutes > 0 ? TimeInterval(sleepTimerMinutes * 60) : nil }

    /// When the session ends: its full length, or earlier if the sleep timer is shorter.
    var endsAt: TimeInterval { min(duration, sleepTimer ?? duration) }

    /// When the soundscape stops: the sleep timer if set (even past the session), else the session end.
    var audioStopsAt: TimeInterval { sleepTimer ?? duration }

    func start() {
        guard ticker == nil else { return }
        lastTick = .now
        onEvent?(.started)
        ticker = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .milliseconds(50))
                self?.tick()
            }
        }
    }

    func togglePause() {
        guard !isFinished else { return }
        isPaused.toggle()
        lastTick = .now
        onEvent?(isPaused ? .paused : .resumed)
    }

    func stop() {
        ticker?.cancel()
        ticker = nil
    }

    /// Test hook: advance time without the clock.
    func advance(by seconds: TimeInterval) {
        elapsed = min(endsAt, elapsed + seconds)
        update()
    }

    /// DEBUG: `-timeScale 60` makes a minute pass in a second (UI tests).
    private static let timeScale: Double = {
        #if DEBUG
        let args = ProcessInfo.processInfo.arguments
        if let i = args.firstIndex(of: "-timeScale"), i + 1 < args.count, let v = Double(args[i + 1]) { return v }
        #endif
        return 1
    }()

    private func tick() {
        let now = Date.now
        defer { lastTick = now }
        guard !isPaused, !isFinished, let last = lastTick else { return }
        elapsed = min(endsAt, elapsed + now.timeIntervalSince(last) * Self.timeScale)
        update()
    }

    private func update() {
        if elapsed >= endsAt && !isFinished {
            isFinished = true
            stop()
            onEvent?(.finished)
            return
        }
        let (newPhase, scale) = Self.breath(at: elapsed, pattern: config.type.pattern)
        breathScale = scale
        if newPhase != phase {
            phase = newPhase
            onEvent?(.phaseChanged)
        }
    }

    /// The breath phase and circle scale at time `t` for a repeating pattern.
    nonisolated static func breath(at t: TimeInterval, pattern: [(phase: BreathPhase, seconds: Double)]) -> (BreathPhase, Double) {
        let cycle = pattern.reduce(0) { $0 + $1.seconds }
        var x = t.truncatingRemainder(dividingBy: cycle)
        for step in pattern {
            if x < step.seconds {
                let f = x / step.seconds
                let eased = (1 - cos(f * .pi)) / 2
                let scale: Double = switch step.phase {
                case .inhale: 0.92 + 0.08 * eased
                case .hold: 1.0
                case .exhale: 1.0 - 0.08 * eased
                case .holdOut: 0.92
                }
                return (step.phase, scale)
            }
            x -= step.seconds
        }
        return (pattern[0].phase, 0.92)
    }
}

enum TimeText {
    /// m:ss
    static func clock(_ seconds: TimeInterval) -> String {
        let s = Int(seconds.rounded(.down))
        return "\(s / 60):\(String(format: "%02d", s % 60))"
    }
}
