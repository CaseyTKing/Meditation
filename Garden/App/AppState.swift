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
        let date = Calendar.current.date(from: DateComponents(hour: reminderHour, minute: reminderMinute)) ?? .now
        return date.formatted(date: .omitted, time: .shortened).lowercased()
    }

    var sleepTimerText: String { sleepTimerMinutes == 0 ? "Off" : "\(sleepTimerMinutes) min" }
}

enum Route: Hashable {
    case picker
    case sounds(pickerMode: Bool)
    case mixer(UUID?)
    case decorate
    #if LETTERS
    case mailbox
    case sendLetter
    case sentLetters
    #endif
    case settings
    case companion
    #if LETTERS
    case pairing
    #endif
    case about
}

/// A session about to start or running.
struct SessionConfig: Identifiable, Equatable, Sendable {
    var id = UUID()
    var type: SessionType
    var minutes: Int
    var sound: SoundChoice
    var startedAt = Date.now
}

/// The finished session shown on Complete.
struct SessionResult: Equatable, Sendable {
    var config: SessionConfig
    var completedSeconds: Int
    var seedsEarned: Int
}

/// The app's state, mirrored to SwiftData through `Store`. Views read and write
/// these properties; persistence follows each change.
@MainActor
@Observable
final class AppState {
    let seasons: SeasonService
    @ObservationIgnored private let store: Store?
    #if LETTERS
    @ObservationIgnored lazy var letterService = LetterService(app: self)
    #endif
    @ObservationIgnored private var loading = false

    var settings = UserSettings() {
        didSet {
            if settings.seasonOverride != oldValue.seasonOverride { seasons.override = settings.seasonOverride }
            if settings.spatialAudio != oldValue.spatialAudio { AudioEngine.shared.spatialEnabled = settings.spatialAudio }
            if settings.reminderOn != oldValue.reminderOn || settings.reminderHour != oldValue.reminderHour
                || settings.reminderMinute != oldValue.reminderMinute { rescheduleReminder() }
            persistSettings()
        }
    }
    var hasOnboarded = false { didSet { persistSettings() } }
    var companion: CompanionAppearance = .defaultCat {
        didSet {
            if companion.name != oldValue.name { rescheduleReminder() }
            persistCompanion()
        }
    }
    private(set) var ownedAccessories: Set<Accessory> = [.auto, .none, .scarf] { didSet { persistCompanion() } }
    private(set) var ledger = SeedLedger()
    private(set) var sessions: [Session] = []
    var decorations: [SceneDecor] = [] { didSet { if !loading { store?.sync(decorations: decorations) } } }
    var letters: [Letter] = [] { didSet { if !loading { store?.sync(letters: letters, box: "inbox") } } }
    var sentLetters: [Letter] = [] { didSet { if !loading { store?.sync(letters: sentLetters, box: "sent") } } }
    var mixes: [SoundMix] = [] { didSet { if !loading { store?.sync(mixes: mixes) } } }

    // Navigation
    var path: [Route] = []
    var activeSession: SessionConfig?
    var completedSession: SessionResult?
    #if LETTERS
    var openLetter: Letter?
    #endif
    var toast: String?

    #if LETTERS && DEBUG
    /// Stores letters locally so the whole flow works on one device (§7.6).
    var simulatePartner = true
    #endif

    init(store: Store? = nil, seasons: SeasonService = SeasonService()) {
        self.store = store
        self.seasons = seasons
        if let store { load(store.load()) }
    }

    private func load(_ s: Store.Snapshot) {
        loading = true
        defer { loading = false }
        settings = s.settings
        hasOnboarded = s.hasOnboarded
        companion = s.companion
        ownedAccessories = s.ownedAccessories
        ledger = s.ledger
        sessions = s.sessions
        decorations = s.decorations
        mixes = s.mixes
        letters = s.letters
        sentLetters = s.sentLetters
        seasons.override = s.settings.seasonOverride
    }

    var seedBalance: Int { ledger.balance }
    var season: Season { seasons.season }
    #if LETTERS
    var unreadLetters: [Letter] { letters.filter(\.isUnread) }
    var hasUnreadLetter: Bool { !unreadLetters.isEmpty }
    var isWriter: Bool {
        #if DEBUG
        settings.role == .writer || simulatePartner
        #else
        settings.role == .writer
        #endif
    }
    #else
    /// Letters are archived: the mailbox is scenery.
    var hasUnreadLetter: Bool { false }
    #endif

    func soundName(_ choice: SoundChoice) -> String {
        switch choice {
        case .preset(let layer): layer.presetTitle
        case .mix(let id): mixes.first { $0.id == id }?.name ?? "A saved mix"
        }
    }

    func mix(_ id: UUID) -> SoundMix? { mixes.first { $0.id == id } }

    func show(_ message: String) {
        withAnimation(.spring(duration: 0.3)) { toast = message }
        Task { @MainActor [weak self] in
            try? await Task.sleep(for: .seconds(2.6))
            if self?.toast == message { withAnimation { self?.toast = nil } }
        }
    }

    // MARK: Seeds

    private func earn(_ amount: Int, _ reason: SeedReason) {
        guard amount > 0 else { return }
        let date = Date.now
        ledger.earn(amount, reason, date: date)
        store?.append(amount, reason, date: date)
    }

    private func spend(_ amount: Int, _ reason: SeedReason) -> Bool {
        let date = Date.now
        guard ledger.spend(amount, reason, date: date) else { return false }
        if amount > 0 { store?.append(-amount, reason, date: date) }
        return true
    }

    // MARK: Sessions

    /// Records a finished or ended session. Returns the Complete screen's result if it counts.
    @discardableResult
    func recordSession(_ config: SessionConfig, completedSeconds: Int) -> SessionResult? {
        let session = Session(id: config.id, type: config.type, minutes: config.minutes, sound: config.sound,
                              startedAt: config.startedAt, completedSeconds: completedSeconds)
        let seeds = SessionService.seeds(for: session, previous: sessions)
        sessions.append(session)
        store?.save(session: session)
        guard session.counts else { return nil }
        earn(seeds.session, .session)
        earn(seeds.dailyBonus, .dailyBonus)
        return SessionResult(config: config, completedSeconds: completedSeconds,
                             seedsEarned: seeds.session + seeds.dailyBonus)
    }

    func setMood(_ mood: Mood, for sessionID: UUID) {
        guard let i = sessions.firstIndex(where: { $0.id == sessionID }) else { return }
        sessions[i].mood = mood
        store?.save(session: sessions[i])
    }

    // MARK: Decorations and accessories

    /// Buys and places an item. Returns false if there aren't enough seeds or the garden is full.
    @discardableResult
    func buyDecor(_ kind: DecorKind, x: Double, y: Double) -> Bool {
        guard decorations.count < SeedRules.maxDecorations, spend(kind.price, .purchaseDecor) else { return false }
        decorations.append(SceneDecor(id: UUID(), kind: kind, x: x, y: y))
        return true
    }

    func moveDecor(_ id: UUID, x: Double, y: Double) {
        guard let i = decorations.firstIndex(where: { $0.id == id }) else { return }
        decorations[i].x = x
        decorations[i].y = y
    }

    /// Removes an item and refunds half its price, rounded down.
    func removeDecor(_ id: UUID) {
        guard let item = decorations.first(where: { $0.id == id }) else { return }
        decorations.removeAll { $0.id == id }
        earn(SeedRules.refund(for: item.kind), .refund)
    }

    /// Buys an accessory, owned forever. Returns false if there aren't enough seeds.
    @discardableResult
    func buyAccessory(_ accessory: Accessory) -> Bool {
        if ownedAccessories.contains(accessory) || accessory.price == 0 { return true }
        guard spend(accessory.price, .purchaseAccessory) else { return false }
        ownedAccessories.insert(accessory)
        return true
    }

    func owns(_ accessory: Accessory) -> Bool { accessory.price == 0 || ownedAccessories.contains(accessory) }

    // MARK: Notifications

    /// Turns reminders on (asking permission first) or off. Turns the toggle back off if denied.
    func setReminders(_ on: Bool) {
        settings.reminderOn = on
        guard on else { return }
        Task {
            if await !NotificationService.requestAuthorization() {
                settings.reminderOn = false
                show("Notifications are off in Settings")
            }
        }
    }

    #if LETTERS
    func setLetterAlerts(_ on: Bool) {
        settings.letterAlerts = on
        guard on else { return }
        Task {
            if await !NotificationService.requestAuthorization() {
                settings.letterAlerts = false
                show("Notifications are off in Settings")
            }
        }
    }
    #endif

    private func rescheduleReminder() {
        guard !loading, store != nil else { return }
        let (on, hour, minute, name) = (settings.reminderOn, settings.reminderHour, settings.reminderMinute,
                                        companion.name)
        Task {
            if on {
                await NotificationService.scheduleDailyReminder(hour: hour, minute: minute, companionName: name)
            } else {
                await NotificationService.cancelDailyReminder()
            }
        }
    }

    // MARK: Persistence

    private func persistSettings() {
        guard !loading else { return }
        store?.save(settings: settings, hasOnboarded: hasOnboarded)
    }

    private func persistCompanion() {
        guard !loading else { return }
        store?.save(companion: companion, owned: ownedAccessories)
    }
}

extension AppState {
    /// Sample data matching the designs (previews and DEBUG screenshots).
    static func sample(season: Season? = nil, unread: Bool = true) -> AppState {
        let state = AppState(seasons: SeasonService(override: season))
        state.settings.seasonOverride = season
        state.hasOnboarded = true
        state.ledger.earn(12, .starter)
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
