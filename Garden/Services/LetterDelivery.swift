#if LETTERS // Letters are archived for now: see README, "Bringing letters back".
import Foundation

/// When a letter is revealed (§7.6). The writer only stores the rule; the listener's
/// device works out `deliverAt` when it fetches the letter.
enum LetterDelivery {
    /// "Bedtime" is the listener's reminder time if set, otherwise 21:30.
    static func bedtime(reminderOn: Bool, hour: Int, minute: Int) -> (hour: Int, minute: Int) {
        reminderOn ? (hour, minute) : (21, 30)
    }

    /// The reveal time for a letter fetched at `fetchedAt`, or nil for "after her next session".
    /// Tonight's bedtime that has already passed means "now".
    static func deliverAt(rule: DeliveryRule, date: Date?, fetchedAt: Date,
                          bedtime: (hour: Int, minute: Int), calendar: Calendar = .current) -> Date? {
        switch rule {
        case .now:
            return fetchedAt
        case .date:
            return date ?? fetchedAt
        case .bedtime:
            let tonight = calendar.date(bySettingHour: bedtime.hour, minute: bedtime.minute, second: 0, of: fetchedAt)
                ?? fetchedAt
            return max(tonight, fetchedAt)
        case .afterNextSession:
            return nil
        }
    }

    /// Whether a pending letter should be revealed now.
    static func isDue(_ letter: Letter, now: Date, sessionJustCompleted: Bool) -> Bool {
        guard letter.deliveredAt == nil else { return false }
        if letter.rule == .afterNextSession { return sessionJustCompleted }
        guard let at = letter.deliverAt else { return false }
        return at <= now
    }
}
#endif
