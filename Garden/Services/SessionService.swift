import Foundation

struct Session: Identifiable, Equatable, Sendable {
    var id = UUID()
    var type: SessionType
    var minutes: Int
    var sound: SoundChoice
    var startedAt: Date
    var completedSeconds: Int
    var mood: Mood?

    var counts: Bool { SeedRules.counts(completedSeconds: completedSeconds, minutes: minutes) }
}

enum SessionService {
    /// Seeds for a finished session: the per-minute seeds plus the first-of-the-day bonus.
    static func seeds(for session: Session, previous: [Session], calendar: Calendar = .current)
        -> (session: Int, dailyBonus: Int) {
        guard session.counts else { return (0, 0) }
        let earlierToday = previous.contains {
            $0.id != session.id && $0.counts && calendar.isDate($0.startedAt, inSameDayAs: session.startedAt)
        }
        return (SeedRules.seeds(completedSeconds: session.completedSeconds), earlierToday ? 0 : 1)
    }
}
