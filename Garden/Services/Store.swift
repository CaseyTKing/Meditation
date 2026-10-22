import Foundation
import SwiftData

/// SwiftData persistence behind `AppState`. All reads happen once at launch;
/// writes are small and immediate.
@MainActor
final class Store {
    let container: ModelContainer
    private var context: ModelContext { container.mainContext }

    static let schema = Schema([SettingsRecord.self, CompanionRecord.self, SessionRecord.self, SeedTransaction.self,
                                PlacedDecor.self, MixRecord.self, LetterCache.self])

    init(inMemory: Bool = false) throws {
        let config: ModelConfiguration
        if inMemory {
            config = ModelConfiguration(schema: Self.schema, isStoredInMemoryOnly: true, cloudKitDatabase: .none)
        } else {
            // Application Support doesn't exist on a fresh install.
            let dir = URL.applicationSupportDirectory
            try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
            config = ModelConfiguration(schema: Self.schema, url: dir.appending(path: "Garden.store"),
                                        cloudKitDatabase: .none)
        }
        container = try ModelContainer(for: Self.schema, configurations: config)
    }

    // MARK: Load

    struct Snapshot {
        var settings: UserSettings
        var hasOnboarded: Bool
        var companion: CompanionAppearance
        var ownedAccessories: Set<Accessory>
        var ledger: SeedLedger
        var sessions: [Session]
        var decorations: [SceneDecor]
        var mixes: [SoundMix]
        var letters: [Letter]
        var sentLetters: [Letter]
    }

    func load() -> Snapshot {
        let s = settingsRecord()
        let c = companionRecord()
        var ledger = SeedLedger()
        let transactions = (try? context.fetch(FetchDescriptor<SeedTransaction>(sortBy: [SortDescriptor(\.date)]))) ?? []
        if transactions.isEmpty {
            // First launch: a few seeds to start with.
            let starter = SeedTransaction(amount: SeedRules.starterSeeds, reason: .starter)
            context.insert(starter)
            save()
            ledger.earn(starter.amount, .starter, date: starter.date)
        }
        for t in transactions {
            let reason = SeedReason(rawValue: t.reason) ?? .session
            if t.amount >= 0 { ledger.earn(t.amount, reason, date: t.date) } else { ledger.spend(-t.amount, reason, date: t.date) }
        }

        let sessions = ((try? context.fetch(FetchDescriptor<SessionRecord>(sortBy: [SortDescriptor(\.startedAt)]))) ?? [])
            .map { r in
                Session(id: r.id, type: SessionType(rawValue: r.type) ?? .calm, minutes: r.minutes,
                        sound: SoundChoice(ref: r.soundRef) ?? .preset(.fire), startedAt: r.startedAt,
                        completedSeconds: r.completedSeconds, mood: r.mood.flatMap(Mood.init(rawValue:)))
            }
        let decor = ((try? context.fetch(FetchDescriptor<PlacedDecor>(sortBy: [SortDescriptor(\.placedAt)]))) ?? [])
            .compactMap { r in DecorKind(rawValue: r.kind).map { SceneDecor(id: r.id, kind: $0, x: r.x, y: r.y) } }
        let mixes = ((try? context.fetch(FetchDescriptor<MixRecord>(sortBy: [SortDescriptor(\.createdAt)]))) ?? [])
            .map { SoundMix(id: $0.id, name: $0.name, layers: $0.layers, createdAt: $0.createdAt) }
        let letters = ((try? context.fetch(FetchDescriptor<LetterCache>(sortBy: [SortDescriptor(\.createdAt)]))) ?? [])

        return Snapshot(
            settings: settings(from: s), hasOnboarded: s.hasOnboarded,
            companion: CompanionAppearance(species: Species(rawValue: c.species) ?? .cat, coat: c.coat,
                                           accessory: Accessory(rawValue: c.accessory) ?? .auto,
                                           accessoryColor: c.accessoryColor, name: c.name),
            ownedAccessories: Set(c.ownedAccessories.compactMap(Accessory.init(rawValue:))),
            ledger: ledger, sessions: sessions, decorations: decor, mixes: mixes,
            letters: letters.filter { $0.box == "inbox" }.map(letter(from:)),
            sentLetters: letters.filter { $0.box == "sent" }.map(letter(from:)))
    }

    // MARK: Save

    func save(settings u: UserSettings, hasOnboarded: Bool) {
        let s = settingsRecord()
        s.role = u.role.rawValue
        s.reminderOn = u.reminderOn
        s.reminderHour = u.reminderHour
        s.reminderMinute = u.reminderMinute
        s.letterAlerts = u.letterAlerts
        s.spatialAudio = u.spatialAudio
        s.haptics = u.haptics
        s.sleepTimerMinutes = u.sleepTimerMinutes
        s.seasonOverride = u.seasonOverride?.rawValue
        s.lastSessionType = u.lastSessionType.rawValue
        s.lastMinutes = u.lastMinutes
        s.lastSoundRef = u.lastSound.ref
        s.hasOnboarded = hasOnboarded
        save()
    }

    func save(companion a: CompanionAppearance, owned: Set<Accessory>) {
        let c = companionRecord()
        c.species = a.species.rawValue
        c.coat = a.coat
        c.accessory = a.accessory.rawValue
        c.accessoryColor = a.accessoryColor
        c.name = a.name
        c.ownedAccessories = owned.map(\.rawValue).sorted()
        save()
    }

    func append(_ amount: Int, _ reason: SeedReason, date: Date) {
        context.insert(SeedTransaction(amount: amount, reason: reason, date: date))
        save()
    }

    func save(session: Session) {
        let id = session.id
        let existing = try? context.fetch(FetchDescriptor<SessionRecord>(predicate: #Predicate { $0.id == id })).first
        let r = existing ?? SessionRecord(id: session.id, type: session.type, minutes: session.minutes,
                                          soundRef: session.sound.ref, startedAt: session.startedAt,
                                          completedSeconds: session.completedSeconds)
        r.completedSeconds = session.completedSeconds
        r.mood = session.mood?.rawValue
        if existing == nil { context.insert(r) }
        save()
    }

    func sync(decorations: [SceneDecor]) {
        let records = (try? context.fetch(FetchDescriptor<PlacedDecor>())) ?? []
        let ids = Set(decorations.map(\.id))
        for r in records where !ids.contains(r.id) { context.delete(r) }
        let byId = Dictionary(records.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        for d in decorations {
            if let r = byId[d.id] { r.x = d.x; r.y = d.y } else {
                context.insert(PlacedDecor(id: d.id, kind: d.kind, x: d.x, y: d.y))
            }
        }
        save()
    }

    func sync(mixes: [SoundMix]) {
        let records = (try? context.fetch(FetchDescriptor<MixRecord>())) ?? []
        let ids = Set(mixes.map(\.id))
        for r in records where !ids.contains(r.id) { context.delete(r) }
        let byId = Dictionary(records.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        for m in mixes {
            if let r = byId[m.id] { r.name = m.name; r.layers = m.layers } else {
                context.insert(MixRecord(id: m.id, name: m.name, layers: m.layers, createdAt: m.createdAt))
            }
        }
        save()
    }

    func sync(letters: [Letter], box: String) {
        let records = ((try? context.fetch(FetchDescriptor<LetterCache>())) ?? []).filter { $0.box == box }
        let ids = Set(letters.map(\.id))
        for r in records where !ids.contains(r.id) {
            if let path = r.photoPath { try? FileManager.default.removeItem(at: Self.photoURL(path)) }
            context.delete(r)
        }
        let byId = Dictionary(records.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        for l in letters {
            let r = byId[l.id] ?? {
                let new = LetterCache(id: l.id, box: box)
                context.insert(new)
                return new
            }()
            r.title = l.title
            r.body = l.body
            r.seal = l.seal.rawValue
            r.signOff = l.signOff
            r.rule = l.rule.rawValue
            r.deliverAt = l.deliverAt
            r.createdAt = l.createdAt
            r.deliveredAt = l.deliveredAt
            r.readAt = l.readAt
            r.heartedAt = l.heartedAt
            if let photo = l.photo, r.photoPath == nil {
                let path = "\(l.id.uuidString).jpg"
                try? photo.write(to: Self.photoURL(path), options: .atomic)
                r.photoPath = path
            } else if l.photo == nil, let path = r.photoPath {
                try? FileManager.default.removeItem(at: Self.photoURL(path))
                r.photoPath = nil
            }
        }
        save()
    }

    // MARK: Helpers

    private func save() {
        do { try context.save() } catch { print("Store save failed: \(error)") }
    }

    private func settingsRecord() -> SettingsRecord {
        if let r = try? context.fetch(FetchDescriptor<SettingsRecord>()).first { return r }
        let r = SettingsRecord()
        context.insert(r)
        return r
    }

    private func companionRecord() -> CompanionRecord {
        if let r = try? context.fetch(FetchDescriptor<CompanionRecord>()).first { return r }
        let r = CompanionRecord()
        context.insert(r)
        return r
    }

    private func settings(from s: SettingsRecord) -> UserSettings {
        var u = UserSettings()
        u.role = Role(rawValue: s.role) ?? .unpaired
        u.reminderOn = s.reminderOn
        u.reminderHour = s.reminderHour
        u.reminderMinute = s.reminderMinute
        u.letterAlerts = s.letterAlerts
        u.spatialAudio = s.spatialAudio
        u.haptics = s.haptics
        u.sleepTimerMinutes = s.sleepTimerMinutes
        u.seasonOverride = s.seasonOverride.flatMap(Season.init(rawValue:))
        u.lastSessionType = SessionType(rawValue: s.lastSessionType) ?? .calm
        u.lastMinutes = s.lastMinutes
        u.lastSound = SoundChoice(ref: s.lastSoundRef) ?? .preset(.fire)
        return u
    }

    private func letter(from r: LetterCache) -> Letter {
        Letter(id: r.id, title: r.title, body: r.body,
               photo: r.photoPath.flatMap { try? Data(contentsOf: Self.photoURL($0)) },
               seal: SealColor(rawValue: r.seal) ?? .clay, signOff: r.signOff,
               rule: DeliveryRule(rawValue: r.rule) ?? .now, deliverAt: r.deliverAt, createdAt: r.createdAt,
               deliveredAt: r.deliveredAt, readAt: r.readAt, heartedAt: r.heartedAt)
    }

    static func photoURL(_ name: String) -> URL {
        let dir = URL.applicationSupportDirectory.appending(path: "LetterPhotos", directoryHint: .isDirectory)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir.appending(path: name)
    }
}
