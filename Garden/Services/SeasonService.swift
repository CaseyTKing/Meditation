import SwiftUI
import Observation

enum Season: String, CaseIterable, Codable, Identifiable, Sendable {
    case autumn, winter, spring, summer

    var id: String { rawValue }

    /// Northern-hemisphere meteorological seasons (§1).
    static func current(date: Date = .now, calendar: Calendar = .current) -> Season {
        switch calendar.component(.month, from: date) {
        case 3...5: .spring
        case 6...8: .summer
        case 9...11: .autumn
        default: .winter
        }
    }

    var title: String { rawValue.capitalized }

    var subtitle: String {
        switch self {
        case .autumn: "The leaves are falling softly"
        case .winter: "Snow is settling on the garden"
        case .spring: "Something is blooming"
        case .summer: "Warm grass, slow breaths"
        }
    }

    var palette: SeasonPalette {
        switch self {
        case .autumn:
            SeasonPalette(sky: Color(hex: "#F4D8C2"), sun: Color(hex: "#F6B98A"), hillFar: Color(hex: "#D9A47E"),
                          ground: Color(hex: "#C98B64"), leaf: Color(hex: "#D9622B"), leafDark: Color(hex: "#B5481F"),
                          trunk: Color(hex: "#6B4330"), decor: Color(hex: "#E07B39"), particle: Color(hex: "#D9622B"),
                          accent: Color(hex: "#8C3B2B"), cushion: Color(hex: "#EBD0B2"))
        case .winter:
            SeasonPalette(sky: Color(hex: "#DCE6EE"), sun: Color(hex: "#F4F1E8"), hillFar: Color(hex: "#B9C9D6"),
                          ground: Color(hex: "#EEF2F5"), leaf: Color(hex: "#6E8F82"), leafDark: Color(hex: "#557568"),
                          trunk: Color(hex: "#5A4436"), decor: Color(hex: "#C9D6E0"), particle: Color(hex: "#FFFFFF"),
                          accent: Color(hex: "#3D5A80"), cushion: Color(hex: "#C7D3DD"))
        case .spring:
            SeasonPalette(sky: Color(hex: "#E4EFD9"), sun: Color(hex: "#FBE6A2"), hillFar: Color(hex: "#B7D3A0"),
                          ground: Color(hex: "#9CC487"), leaf: Color(hex: "#F2B5C4"), leafDark: Color(hex: "#E08FA5"),
                          trunk: Color(hex: "#6B4F3A"), decor: Color(hex: "#F7D35E"), particle: Color(hex: "#F2B5C4"),
                          accent: Color(hex: "#3F6E44"), cushion: Color(hex: "#F6E3C9"))
        case .summer:
            SeasonPalette(sky: Color(hex: "#CFE6F2"), sun: Color(hex: "#FFD66B"), hillFar: Color(hex: "#9DCB8A"),
                          ground: Color(hex: "#7DB86A"), leaf: Color(hex: "#4E9A4A"), leafDark: Color(hex: "#3A7D3A"),
                          trunk: Color(hex: "#6B4F3A"), decor: Color(hex: "#F2885A"), particle: Color(hex: "#FFE9A8"),
                          accent: Color(hex: "#B5482E"), cushion: Color(hex: "#F7E1B5"))
        }
    }
}

/// Publishes the active season: the calendar season unless Settings overrides it.
@MainActor
@Observable
final class SeasonService {
    private(set) var calendarSeason: Season
    var override: Season? {
        didSet { if override != oldValue { onOverrideChange?(override) } }
    }

    var season: Season { override ?? calendarSeason }

    @ObservationIgnored var onOverrideChange: ((Season?) -> Void)?
    @ObservationIgnored private let calendar: Calendar
    @ObservationIgnored private let now: @Sendable () -> Date
    @ObservationIgnored private var midnightTask: Task<Void, Never>?

    init(override: Season? = nil, calendar: Calendar = .current, now: @escaping @Sendable () -> Date = { .now }) {
        self.calendar = calendar
        self.now = now
        self.override = override
        self.calendarSeason = Season.current(date: now(), calendar: calendar)
    }

    /// Re-reads the date. Call on foreground; `start()` also calls it at each midnight.
    func refresh() {
        let current = Season.current(date: now(), calendar: calendar)
        if current != calendarSeason { calendarSeason = current }
    }

    func start() {
        refresh()
        midnightTask?.cancel()
        midnightTask = Task { [weak self] in
            while !Task.isCancelled {
                guard let self else { return }
                let date = self.now()
                let next = self.calendar.nextDate(after: date, matching: DateComponents(hour: 0, minute: 0, second: 1),
                                                  matchingPolicy: .nextTime) ?? date.addingTimeInterval(3600)
                try? await Task.sleep(for: .seconds(max(1, next.timeIntervalSince(date))))
                self.refresh()
            }
        }
    }

    func stop() {
        midnightTask?.cancel()
        midnightTask = nil
    }
}

private struct SeasonKey: EnvironmentKey {
    static let defaultValue: Season = .autumn
}

extension EnvironmentValues {
    var season: Season {
        get { self[SeasonKey.self] }
        set { self[SeasonKey.self] = newValue }
    }
}
