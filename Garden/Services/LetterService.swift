#if LETTERS // Letters are archived for now: see README, "Bringing letters back".
import Foundation

/// Sends, receives and reveals letters (§7.6). In Simulate-partner mode both people
/// are this device; otherwise letters travel through CloudKit.
@MainActor
final class LetterService {
    private unowned let app: AppState
    private lazy var cloud = CloudLetters()
    private var nextDeliveryTask: Task<Void, Never>?
    private var flushing = false

    init(app: AppState) {
        self.app = app
    }

    enum SendError: LocalizedError {
        case notSignedIn, notPaired

        var errorDescription: String? {
            switch self {
            case .notSignedIn: "Sign in to iCloud in Settings to send letters"
            case .notPaired: "Pair with your partner first, in Settings"
            }
        }
    }

    private var usesCloud: Bool {
        #if DEBUG
        !app.simulatePartner
        #else
        true
        #endif
    }

    // MARK: Writer

    func send(_ letter: Letter) async throws {
        var letter = letter
        letter.photo = letter.photo.flatMap { ImageScaler.jpeg(fromImageData: $0) }
        letter.createdAt = .now
        guard usesCloud else {
            app.sentLetters.append(letter)
            receive([letter])
            return
        }
        guard await cloud.accountAvailable() else { throw SendError.notSignedIn }
        guard app.settings.role == .writer else { throw SendError.notPaired }
        app.sentLetters.append(letter)
        Outbox.add(letter.id)
        await flushOutbox()
    }

    /// Uploads queued letters, retrying with backoff while offline.
    func flushOutbox() async {
        guard usesCloud, !flushing else { return }
        flushing = true
        defer { flushing = false }
        var delay: Double = 2
        while let id = Outbox.ids.first {
            guard let letter = app.sentLetters.first(where: { $0.id == id }) else { Outbox.remove(id); continue }
            do {
                try await cloud.upload(letter)
                Outbox.remove(id)
                delay = 2
            } catch {
                try? await Task.sleep(for: .seconds(delay))
                delay = min(delay * 2, 300)
            }
        }
    }

    // MARK: Listener

    /// Adds newly fetched letters and works out when each is revealed.
    func receive(_ incoming: [Letter], now: Date = .now) {
        let bedtime = LetterDelivery.bedtime(reminderOn: app.settings.reminderOn, hour: app.settings.reminderHour,
                                             minute: app.settings.reminderMinute)
        for var letter in incoming where !app.letters.contains(where: { $0.id == letter.id }) {
            letter.deliverAt = LetterDelivery.deliverAt(rule: letter.rule, date: letter.deliverAt, fetchedAt: now,
                                                        bedtime: bedtime)
            letter.deliveredAt = nil
            letter.readAt = nil
            app.letters.append(letter)
            // A future reveal gets its notification scheduled now, so it arrives even if the app is closed.
            if let at = letter.deliverAt, at > now, app.settings.letterAlerts {
                let id = letter.id
                ScheduledAlerts.add(id)
                Task { await NotificationService.scheduleLetterArrival(id: id, at: at) }
            }
        }
        deliverDue(now: now)
    }

    /// Reveals letters whose time has come. Returns those just delivered.
    @discardableResult
    func deliverDue(now: Date = .now, sessionJustCompleted: Bool = false) -> [Letter] {
        var delivered: [Letter] = []
        for i in app.letters.indices where LetterDelivery.isDue(app.letters[i], now: now,
                                                                 sessionJustCompleted: sessionJustCompleted) {
            let id = app.letters[i].id
            app.letters[i].deliveredAt = now
            delivered.append(app.letters[i])
            // Dated letters already have their notification scheduled for this moment.
            if ScheduledAlerts.remove(id) == false && app.settings.letterAlerts {
                Task { await NotificationService.scheduleLetterArrival(id: id, at: nil) }
            }
        }
        delivered.forEach(report)
        scheduleNextDelivery(now: now)
        return delivered
    }

    /// Called when a session completes: "After her next session" letters arrive now.
    func sessionCompleted() -> [Letter] {
        deliverDue(sessionJustCompleted: true)
    }

    func markRead(_ id: UUID) {
        guard let i = app.letters.firstIndex(where: { $0.id == id }), app.letters[i].readAt == nil else { return }
        app.letters[i].readAt = .now
        report(app.letters[i])
    }

    func sendHeart(_ id: UUID) {
        guard let i = app.letters.firstIndex(where: { $0.id == id }), app.letters[i].heartedAt == nil else { return }
        app.letters[i].heartedAt = .now
        let letter = app.letters[i]
        report(letter)
        if usesCloud {
            Task { try? await cloud.sendHeart(for: letter) }
        } else {
            // The writer is this same device: let them know.
            Task { await NotificationService.notifyHeart(letterTitle: letter.title) }
        }
    }

    /// Fetches new letters (listener) or delivery news (writer), then reveals what's due.
    func refresh() async {
        if usesCloud {
            switch app.settings.role {
            case .listener:
                if let letters = try? await cloud.fetchIncoming() { receive(letters) }
            case .writer:
                if let updates = try? await cloud.fetchSentUpdates() { apply(updates) }
                await flushOutbox()
            case .unpaired:
                break
            }
        }
        deliverDue()
    }

    // MARK: Helpers

    /// Shares delivered, read and heart states with the writer.
    private func report(_ letter: Letter) {
        if usesCloud {
            Task { try? await cloud.updateListenerState(letter) }
        } else if let i = app.sentLetters.firstIndex(where: { $0.id == letter.id }) {
            app.sentLetters[i].deliveredAt = letter.deliveredAt
            app.sentLetters[i].readAt = letter.readAt
            app.sentLetters[i].heartedAt = letter.heartedAt
        }
    }

    private func apply(_ updates: [CloudLetters.SentUpdate]) {
        for u in updates {
            guard let i = app.sentLetters.firstIndex(where: { $0.id == u.id }) else { continue }
            app.sentLetters[i].deliveredAt = u.deliveredAt ?? app.sentLetters[i].deliveredAt
            app.sentLetters[i].readAt = u.readAt ?? app.sentLetters[i].readAt
            if u.hearted && app.sentLetters[i].heartedAt == nil { app.sentLetters[i].heartedAt = .now }
        }
    }

    /// While the app is open, reveal the next dated letter on time.
    private func scheduleNextDelivery(now: Date) {
        nextDeliveryTask?.cancel()
        let next = app.letters.filter { $0.deliveredAt == nil }.compactMap(\.deliverAt).filter { $0 > now }.min()
        guard let next else { return }
        nextDeliveryTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(next.timeIntervalSinceNow + 0.5))
            guard !Task.isCancelled else { return }
            self?.deliverDue()
        }
    }
}

/// Letters whose arrival notification is already scheduled, kept across launches.
enum ScheduledAlerts {
    private static let key = "letters.scheduledAlerts"

    static func add(_ id: UUID) {
        var ids = Set(UserDefaults.standard.stringArray(forKey: key) ?? [])
        ids.insert(id.uuidString)
        UserDefaults.standard.set(Array(ids), forKey: key)
    }

    /// Removes the id; returns whether it was there.
    @discardableResult
    static func remove(_ id: UUID) -> Bool {
        var ids = Set(UserDefaults.standard.stringArray(forKey: key) ?? [])
        let had = ids.remove(id.uuidString) != nil
        UserDefaults.standard.set(Array(ids), forKey: key)
        return had
    }
}

/// Letters waiting to upload, kept across launches.
enum Outbox {
    private static let key = "letters.outbox"

    static var ids: [UUID] {
        (UserDefaults.standard.stringArray(forKey: key) ?? []).compactMap(UUID.init(uuidString:))
    }

    static func add(_ id: UUID) {
        UserDefaults.standard.set((ids + [id]).map(\.uuidString), forKey: key)
    }

    static func remove(_ id: UUID) {
        UserDefaults.standard.set(ids.filter { $0 != id }.map(\.uuidString), forKey: key)
    }
}
#endif
