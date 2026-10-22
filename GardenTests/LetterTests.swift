#if LETTERS // Letters are archived for now: see README, "Bringing letters back".
import Foundation
import UIKit
import Testing
@testable import Garden

struct LetterDeliveryTests {
    private var calendar: Calendar {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "Europe/London")!
        return c
    }

    private func at(_ hour: Int, _ minute: Int = 0) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 10, day: 21, hour: hour, minute: minute))!
    }

    @Test func nowDeliversOnFetch() {
        let fetched = at(10)
        #expect(LetterDelivery.deliverAt(rule: .now, date: nil, fetchedAt: fetched, bedtime: (21, 30),
                                         calendar: calendar) == fetched)
    }

    @Test func bedtimeUsesReminderTimeOrHalfNine() {
        #expect(LetterDelivery.bedtime(reminderOn: false, hour: 22, minute: 15) == (21, 30))
        #expect(LetterDelivery.bedtime(reminderOn: true, hour: 22, minute: 15) == (22, 15))
        #expect(LetterDelivery.deliverAt(rule: .bedtime, date: nil, fetchedAt: at(10), bedtime: (21, 30),
                                         calendar: calendar) == at(21, 30))
    }

    @Test func bedtimeAlreadyPassedDeliversNow() {
        #expect(LetterDelivery.deliverAt(rule: .bedtime, date: nil, fetchedAt: at(23), bedtime: (21, 30),
                                         calendar: calendar) == at(23))
    }

    @Test func pickedDateIsKept() {
        let date = at(18)
        #expect(LetterDelivery.deliverAt(rule: .date, date: date, fetchedAt: at(9), bedtime: (21, 30),
                                         calendar: calendar) == date)
    }

    @Test func afterNextSessionWaitsForASession() {
        var letter = Letter(title: "t", body: "b", rule: .afterNextSession)
        letter.deliverAt = LetterDelivery.deliverAt(rule: .afterNextSession, date: nil, fetchedAt: at(9),
                                                    bedtime: (21, 30), calendar: calendar)
        #expect(letter.deliverAt == nil)
        #expect(!LetterDelivery.isDue(letter, now: at(23), sessionJustCompleted: false))
        #expect(LetterDelivery.isDue(letter, now: at(23), sessionJustCompleted: true))
    }

    @Test func deliveredLettersAreNeverDueAgain() {
        let letter = Letter(title: "t", body: "b", deliverAt: at(9), deliveredAt: at(9))
        #expect(!LetterDelivery.isDue(letter, now: at(12), sessionJustCompleted: true))
    }
}

/// The whole flow on one device, in Simulate-partner mode.
@MainActor
struct SimulatedPartnerTests {
    private func makeApp() throws -> AppState {
        let app = AppState(store: try Store(inMemory: true))
        app.simulatePartner = true
        app.settings.letterAlerts = false
        return app
    }

    @Test func rightNowArrivesImmediately() async throws {
        let app = try makeApp()
        try await app.letterService.send(Letter(title: "Hi", body: "Hey you", rule: .now))
        #expect(app.sentLetters.count == 1)
        #expect(app.unreadLetters.map(\.title) == ["Hi"])
        #expect(app.sentLetters[0].deliveredAt != nil)
    }

    @Test func afterNextSessionArrivesWhenASessionCompletes() async throws {
        let app = try makeApp()
        try await app.letterService.send(Letter(title: "After", body: "Well done", rule: .afterNextSession))
        #expect(app.unreadLetters.isEmpty)
        #expect(app.sentLetters[0].deliveredAt == nil)

        app.recordSession(SessionConfig(type: .calm, minutes: 3, sound: .preset(.rain)), completedSeconds: 180)
        let delivered = app.letterService.sessionCompleted()
        #expect(delivered.map(\.title) == ["After"])
        #expect(app.hasUnreadLetter)
    }

    @Test func pickedDateWaitsUntilItsTime() async throws {
        let app = try makeApp()
        let later = Date.now.addingTimeInterval(3600)
        try await app.letterService.send(Letter(title: "Later", body: "Soon", rule: .date, deliverAt: later))
        #expect(app.unreadLetters.isEmpty)
        app.letterService.deliverDue(now: later.addingTimeInterval(1))
        #expect(app.unreadLetters.map(\.title) == ["Later"])
    }

    @Test func readAndHeartReachTheWriter() async throws {
        let app = try makeApp()
        try await app.letterService.send(Letter(title: "Hi", body: "Hey you", rule: .now))
        let id = try #require(app.letters.first?.id)
        app.letterService.markRead(id)
        app.letterService.sendHeart(id)
        #expect(!app.hasUnreadLetter)
        #expect(app.sentLetters[0].readAt != nil)
        #expect(app.sentLetters[0].heartedAt != nil)
    }

    @Test func photosAreDownscaled() throws {
        let big = UIGraphicsImageRenderer(size: CGSize(width: 4000, height: 3000)).image { ctx in
            UIColor.orange.setFill()
            ctx.fill(CGRect(x: 0, y: 0, width: 4000, height: 3000))
        }
        let data = try #require(big.pngData())
        let scaled = try #require(ImageScaler.jpeg(fromImageData: data))
        let image = try #require(UIImage(data: scaled))
        #expect(max(image.size.width * image.scale, image.size.height * image.scale) == 1600)
    }

    @Test func lettersPersist() async throws {
        let store = try Store(inMemory: true)
        let app = AppState(store: store)
        app.simulatePartner = true
        app.settings.letterAlerts = false
        try await app.letterService.send(Letter(title: "Kept", body: "Forever", rule: .now))
        let reloaded = AppState(store: store)
        #expect(reloaded.letters.map(\.title) == ["Kept"])
        #expect(reloaded.sentLetters.map(\.title) == ["Kept"])
        #expect(reloaded.letters[0].deliveredAt != nil)
    }
}
#endif
