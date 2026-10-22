import Foundation
import UserNotifications

/// Local notifications (§7.7). Permission is asked only from the Welcome or Settings toggles.
enum NotificationService {
    static let reminderPrefix = "reminder."

    /// Asks for permission if it hasn't been decided yet. Returns whether we may notify.
    static func requestAuthorization() async -> Bool {
        let center = UNUserNotificationCenter.current()
        let settings = await center.notificationSettings()
        switch settings.authorizationStatus {
        case .authorized, .provisional, .ephemeral: return true
        case .denied: return false
        default: return (try? await center.requestAuthorization(options: [.alert, .sound, .badge])) ?? false
        }
    }

    /// Gentle lines that rotate through the week.
    static func reminderLines(name: String) -> [String] {
        [
            "\(name) saved you a spot on the cushion",
            "A few slow breaths before bed?",
            "\(name) is curled up and waiting for you",
            "The garden is quiet. Come and breathe for a minute",
            "Ten minutes, one cushion, no rush",
            "\(name) is yawning. Your turn?",
            "Time to let the day go",
        ]
    }

    /// Schedules the daily reminder as seven weekly notifications so the line rotates.
    static func scheduleDailyReminder(hour: Int, minute: Int, companionName: String) async {
        let center = UNUserNotificationCenter.current()
        await cancelDailyReminder()
        let lines = reminderLines(name: companionName.isEmpty ? "Your companion" : companionName)
        for weekday in 1...7 {
            let content = UNMutableNotificationContent()
            content.title = "RimySpace"
            content.body = lines[(weekday - 1) % lines.count]
            content.sound = .default
            var date = DateComponents()
            date.weekday = weekday
            date.hour = hour
            date.minute = minute
            let request = UNNotificationRequest(identifier: "\(reminderPrefix)\(weekday)", content: content,
                                                trigger: UNCalendarNotificationTrigger(dateMatching: date, repeats: true))
            try? await center.add(request)
        }
    }

    static func cancelDailyReminder() async {
        let center = UNUserNotificationCenter.current()
        let ids = (1...7).map { "\(reminderPrefix)\($0)" }
        center.removePendingNotificationRequests(withIdentifiers: ids)
    }

    #if LETTERS
    /// "A letter is waiting in the garden 💌", now or at a set time.
    static func scheduleLetterArrival(id: UUID, at date: Date?) async {
        let content = UNMutableNotificationContent()
        content.title = "RimySpace"
        content.body = "A letter is waiting in the garden 💌"
        content.sound = .default
        let trigger: UNNotificationTrigger? = date.flatMap { d in
            d > .now ? UNCalendarNotificationTrigger(
                dateMatching: Calendar.current.dateComponents([.year, .month, .day, .hour, .minute, .second], from: d),
                repeats: false) : nil
        }
        try? await UNUserNotificationCenter.current().add(
            UNNotificationRequest(identifier: "letter.\(id.uuidString)", content: content, trigger: trigger))
    }

    static func cancelLetterArrival(id: UUID) {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: ["letter.\(id.uuidString)"])
    }

    /// For the writer: "💛 She loved your letter".
    static func notifyHeart(letterTitle: String) async {
        let content = UNMutableNotificationContent()
        content.title = "💛 She loved your letter"
        content.body = letterTitle
        content.sound = .default
        try? await UNUserNotificationCenter.current().add(
            UNNotificationRequest(identifier: "heart.\(UUID().uuidString)", content: content, trigger: nil))
    }
    #endif
}
