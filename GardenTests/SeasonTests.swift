import Foundation
import Testing
@testable import Garden

struct SeasonTests {
    private var calendar: Calendar {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        return c
    }

    private func date(month: Int, day: Int = 15) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: month, day: day, hour: 12))!
    }

    @Test(arguments: [
        (1, Season.winter), (2, .winter), (3, .spring), (4, .spring), (5, .spring), (6, .summer),
        (7, .summer), (8, .summer), (9, .autumn), (10, .autumn), (11, .autumn), (12, .winter),
    ])
    func monthMapsToSeason(month: Int, expected: Season) {
        #expect(Season.current(date: date(month: month), calendar: calendar) == expected)
    }

    @Test func boundaryDays() {
        #expect(Season.current(date: date(month: 8, day: 31), calendar: calendar) == .summer)
        #expect(Season.current(date: date(month: 9, day: 1), calendar: calendar) == .autumn)
        #expect(Season.current(date: date(month: 2, day: 28), calendar: calendar) == .winter)
        #expect(Season.current(date: date(month: 3, day: 1), calendar: calendar) == .spring)
    }

    @MainActor @Test func overrideWins() {
        let service = SeasonService(calendar: calendar, now: { [date = date(month: 10)] in date })
        #expect(service.season == .autumn)
        service.override = .spring
        #expect(service.season == .spring)
        service.override = nil
        #expect(service.season == .autumn)
    }

    @MainActor @Test func refreshCrossesBoundary() {
        final class Clock: @unchecked Sendable { var now: Date; init(_ d: Date) { now = d } }
        let clock = Clock(date(month: 11, day: 30))
        let service = SeasonService(calendar: calendar, now: { clock.now })
        #expect(service.season == .autumn)
        clock.now = date(month: 12, day: 1)
        service.refresh()
        #expect(service.season == .winter)
    }

    @Test func subtitles() {
        #expect(Season.autumn.subtitle == "The leaves are falling softly")
        #expect(Season.summer.subtitle == "Warm grass, slow breaths")
    }
}
