import SwiftUI
import Observation

enum Role: String, Codable, Sendable {
    case unpaired, listener, writer
}

struct UserSettings: Codable, Equatable, Sendable {
    var role: Role = .unpaired
    var reminderOn = false
    var reminderHour = 21
    var reminderMinute = 30
    var letterAlerts = true
    var spatialAudio = true
    var haptics = true
    var sleepTimerMinutes = 30 // 0 = off
    var seasonOverride: Season?
    var lastSessionType: SessionType = .calm
    var lastMinutes = 10
    var lastSound: SoundChoice = .preset(.fire)

    static let sleepTimerOptions = [0, 15, 30, 45, 60]

    var reminderTimeText: String {
        var c = DateComponents(); c.hour = reminderHour; c.minute = reminderMinute
        let date = Calendar.current.date(from: c) ?? .now
        return date.formatted(date: .omitted, time: .shortened).lowercased()
    }

    var sleepTimerText: String { sleepTimerMinutes == 0 ? "Off" : "\(sleepTimerMinutes) min" }
}

enum Route: Hashable {
    case picker
    case sounds(pickerMode: Bool)
    case mixer(UUID?)
    case decorate
    case mailbox
    case sendLetter
    case sentLetters
    case settings
    case companion
    case pairing
    case about
}

/// A session about to start or running.
struct SessionConfig: Identifiable, Equatable, Sendable {
    var id = UUID()
    var type: SessionType
    var minutes: Int
    var sound: SoundChoice
}

/// The finished session shown on Complete.
struct SessionResult: Equatable, Sendable {
    var config: SessionConfig
    var completedSeconds: Int
    var seedsEarned: Int
}

@MainActor
@Observable
final class AppState {
    let seasons: SeasonService

    var settings = UserSettings() { didSet { settingsDidChange(oldValue) } }
    var companion: CompanionAppearance = .defaultCat
    var ownedAccessories: Set<Accessory> = [.auto, .none, .scarf]
    var seedBalance = 12
    var decorations: [SceneDecor] = []
    var letters: [Letter] = []
    var sentLetters: [Letter] = []
    var mixes: [SoundMix] = []
    var hasOnboarded = true

    // Navigation
    var path: [Route] = []
    var activeSession: SessionConfig?
    var completedSession: SessionResult?
    var openLetter: Letter?
    var toast: String?

    init(seasons: SeasonService = SeasonService()) {
        self.seasons = seasons
    }

    var season: Season { seasons.season }
    var unreadLetters: [Letter] { letters.filter(\.isUnread) }
    var hasUnreadLetter: Bool { !unreadLetters.isEmpty }
    var isWriter: Bool {
        #if DEBUG
        settings.role == .writer || simulatePartner
        #else
        settings.role == .writer
        #endif
    }

    #if DEBUG
    /// Stores letters locally so the whole flow works on one device (§7.6).
    var simulatePartner = true
    #endif

    func soundName(_ choice: SoundChoice) -> String {
        switch choice {
        case .preset(let layer): layer.presetTitle
        case .mix(let id): mixes.first { $0.id == id }?.name ?? "A saved mix"
        }
    }

    func mix(_ id: UUID) -> SoundMix? { mixes.first { $0.id == id } }

    private func settingsDidChange(_ old: UserSettings) {
        if settings.seasonOverride != old.seasonOverride { seasons.override = settings.seasonOverride }
    }

    func show(_ message: String) {
        toast = message
        Task { @MainActor [weak self] in
            try? await Task.sleep(for: .seconds(2.6))
            if self?.toast == message { self?.toast = nil }
        }
    }
}

extension AppState {
    /// Sample data matching the designs.
    static func sample(season: Season? = nil, unread: Bool = true) -> AppState {
        let state = AppState(seasons: SeasonService(override: season))
        state.settings.seasonOverride = season
        state.seedBalance = 12
        state.mixes = [SoundMix(name: "Rainy reading nook", layers: [
            MixLayer(layer: .rain, volume: 70), MixLayer(layer: .fire, volume: 45), MixLayer(layer: .purr, volume: 30),
        ])]
        let day: TimeInterval = 86_400
        state.letters = [
            Letter(title: "Open when you can't sleep", body: "Hey you,\nI hope today was gentle.", createdAt: .now - 2 * day,
                   deliveredAt: .now - 2 * day, readAt: .now - 2 * day),
            Letter(title: "Proud of you", body: "Look at you, breathing like a pro.", seal: .sage,
                   createdAt: .now - 8 * day, deliveredAt: .now - 8 * day, readAt: .now - 8 * day),
            Letter(title: "For a rainy day", body: "Put the kettle on.", seal: .sky, createdAt: .now - 21 * day,
                   deliveredAt: .now - 21 * day, readAt: .now - 21 * day),
        ]
        if unread {
            state.letters.insert(Letter(
                title: "A little note",
                body: "Hey you,\nI hope today was gentle. I'm really proud of you for taking a moment to breathe. Give the cat a scratch behind the ears for me.",
                rule: .afterNextSession, deliveredAt: .now), at: 0)
        }
        return state
    }
}
