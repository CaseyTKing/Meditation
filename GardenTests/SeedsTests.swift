import Foundation
import Testing
@testable import Garden

struct SeedRulesTests {
    @Test(arguments: [(3, 1), (5, 2), (10, 4), (15, 5), (20, 7)])
    func seedsPerFullSession(minutes: Int, seeds: Int) {
        #expect(SeedRules.seeds(completedSeconds: minutes * 60) == seeds)
    }

    @Test func partialMinutesRoundDown() {
        #expect(SeedRules.seeds(completedSeconds: 0) == 0)
        #expect(SeedRules.seeds(completedSeconds: 59) == 0)
        #expect(SeedRules.seeds(completedSeconds: 6 * 60 + 30) == 2)
    }

    @Test func halfwayCounts() {
        #expect(SeedRules.counts(completedSeconds: 300, minutes: 10))
        #expect(!SeedRules.counts(completedSeconds: 299, minutes: 10))
    }

    @Test func refundsHalfRoundedDown() {
        #expect(SeedRules.refund(for: .lantern) == 2)
        #expect(SeedRules.refund(for: .pond) == 6)
        #expect(SeedRules.refund(for: .toadstool) == 1)
    }
}

struct SeedLedgerTests {
    @Test func balanceIsTheSum() {
        var ledger = SeedLedger()
        ledger.earn(5, .starter)
        ledger.earn(4, .session)
        let spent = ledger.spend(3, .purchaseDecor)
        #expect(spent)
        #expect(ledger.balance == 6)
        #expect(ledger.transactions.count == 3)
    }

    @Test func noNegativeBalance() {
        var ledger = SeedLedger()
        ledger.earn(2, .starter)
        let spent = ledger.spend(3, .purchaseDecor)
        #expect(!spent)
        #expect(ledger.balance == 2)
    }
}

struct SessionSeedsTests {
    private let calendar = Calendar(identifier: .gregorian)

    private func session(_ minutes: Int, completed: Int, at date: Date) -> Session {
        Session(type: .calm, minutes: minutes, sound: .preset(.rain), startedAt: date, completedSeconds: completed)
    }

    @Test func firstOfTheDayGetsABonus() {
        let morning = Date(timeIntervalSince1970: 1_800_000_000)
        let first = session(10, completed: 600, at: morning)
        #expect(SessionService.seeds(for: first, previous: [], calendar: calendar) == (4, 1))
        let second = session(5, completed: 300, at: morning.addingTimeInterval(3600))
        #expect(SessionService.seeds(for: second, previous: [first], calendar: calendar) == (2, 0))
    }

    @Test func bonusResetsTheNextDay() {
        let day1 = Date(timeIntervalSince1970: 1_800_000_000)
        let first = session(10, completed: 600, at: day1)
        let next = session(3, completed: 180, at: day1.addingTimeInterval(86_400))
        #expect(SessionService.seeds(for: next, previous: [first], calendar: calendar) == (1, 1))
    }

    @Test func sessionsUnderHalfEarnNothing() {
        let s = session(20, completed: 500, at: .now)
        #expect(SessionService.seeds(for: s, previous: [], calendar: calendar) == (0, 0))
    }

    @Test func earlySessionThatDidNotCountDoesNotTakeTheBonus() {
        let morning = Date(timeIntervalSince1970: 1_800_000_000)
        let abandoned = session(10, completed: 60, at: morning)
        let real = session(10, completed: 600, at: morning.addingTimeInterval(600))
        #expect(SessionService.seeds(for: real, previous: [abandoned], calendar: calendar) == (4, 1))
    }
}

@MainActor
struct AppStateSeedsTests {
    @Test func newUsersStartWithFiveSeeds() throws {
        let app = AppState(store: try Store(inMemory: true))
        #expect(app.seedBalance == 5)
        #expect(!app.hasOnboarded)
    }

    @Test func buyingPlacesAndRemovingRefunds() throws {
        let app = AppState(store: try Store(inMemory: true))
        #expect(app.buyDecor(.lantern, x: 0.5, y: 0.5))
        #expect(app.seedBalance == 0)
        #expect(app.decorations.count == 1)
        #expect(!app.buyDecor(.toadstool, x: 0.1, y: 0.1))
        app.removeDecor(app.decorations[0].id)
        #expect(app.decorations.isEmpty)
        #expect(app.seedBalance == 2)
    }

    @Test func recordingASessionEarnsSeeds() throws {
        let app = AppState(store: try Store(inMemory: true))
        let config = SessionConfig(type: .sleep, minutes: 10, sound: .preset(.rain))
        let result = app.recordSession(config, completedSeconds: 600)
        #expect(result?.seedsEarned == 5) // 4 + daily bonus
        #expect(app.seedBalance == 10)
        #expect(app.recordSession(SessionConfig(type: .calm, minutes: 10, sound: .preset(.rain)),
                                  completedSeconds: 120) == nil)
        #expect(app.seedBalance == 10)
    }

    @Test func accessoriesAreOwnedForever() throws {
        let app = AppState(store: try Store(inMemory: true))
        #expect(app.owns(.scarf))
        #expect(!app.owns(.bandana))
        #expect(app.buyAccessory(.bandana)) // 3 of 5
        #expect(app.owns(.bandana))
        #expect(app.buyAccessory(.bandana)) // free the second time
        #expect(app.seedBalance == 2)
        #expect(!app.buyAccessory(.flowerCrown))
    }
}

@MainActor
struct PersistenceTests {
    @Test func mixesRoundTrip() throws {
        let store = try Store(inMemory: true)
        let app = AppState(store: store)
        app.mixes.append(SoundMix(name: "Rainy reading nook", layers: [
            MixLayer(layer: .rain, volume: 70), MixLayer(layer: .purr, volume: 30),
        ]))
        let reloaded = AppState(store: store)
        #expect(reloaded.mixes.count == 1)
        #expect(reloaded.mixes[0].name == "Rainy reading nook")
        #expect(reloaded.mixes[0].layers == [MixLayer(layer: .rain, volume: 70), MixLayer(layer: .purr, volume: 30)])

        app.mixes[0].layers[0].volume = 40
        app.mixes[0].name = "Rainy nook"
        let edited = AppState(store: store)
        #expect(edited.mixes[0].name == "Rainy nook")
        #expect(edited.mixes[0].layers[0].volume == 40)

        app.mixes.removeAll()
        #expect(AppState(store: store).mixes.isEmpty)
    }

    @Test func settingsCompanionAndSeedsRoundTrip() throws {
        let store = try Store(inMemory: true)
        let app = AppState(store: store)
        app.settings.lastMinutes = 15
        app.settings.lastSound = .preset(.ocean)
        app.settings.seasonOverride = .winter
        app.companion = .defaultDog
        app.hasOnboarded = true
        app.buyDecor(.toadstool, x: 0.2, y: 0.8)

        let reloaded = AppState(store: store)
        #expect(reloaded.settings.lastMinutes == 15)
        #expect(reloaded.settings.lastSound == .preset(.ocean))
        #expect(reloaded.season == .winter)
        #expect(reloaded.companion == .defaultDog)
        #expect(reloaded.hasOnboarded)
        #expect(reloaded.seedBalance == 3)
        #expect(reloaded.decorations.map(\.kind) == [.toadstool])
    }

    @Test func soundChoiceRefs() {
        let id = UUID()
        #expect(SoundChoice(ref: SoundChoice.mix(id).ref) == .mix(id))
        #expect(SoundChoice(ref: "preset:crickets") == .preset(.crickets))
        #expect(SoundChoice(ref: "nonsense") == nil)
    }
}
