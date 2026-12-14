import Foundation
import SwiftData
import UserNotifications

/// Schedules local notifications that remind the user a gift card is about to expire.
enum NotificationService {
    /// Reminders fire this many days before the expiration day.
    static let leadDays = [30, 7]

    /// Local hour reminders fire at, so they never arrive overnight.
    static let reminderHour = 9

    /// Requests notification authorization. Returns whether it was granted.
    @discardableResult
    static func requestAuthorization() async -> Bool {
        let center = UNUserNotificationCenter.current()
        do {
            return try await center.requestAuthorization(options: [.alert, .sound, .badge])
        } catch {
            return false
        }
    }

    /// The moment a reminder `leadDays` before `expiration` should fire:
    /// `reminderHour` local time on that day.
    static func fireDate(for expiration: Date, leadDays: Int, calendar: Calendar = .current) -> Date? {
        guard let day = calendar.date(byAdding: .day, value: -leadDays, to: calendar.startOfDay(for: expiration)) else {
            return nil
        }
        return calendar.date(bySettingHour: reminderHour, minute: 0, second: 0, of: day)
    }

    /// Fire dates still in the future for an expiration, paired with their lead time.
    static func upcomingFireDates(for expiration: Date, now: Date = .now,
                                  calendar: Calendar = .current) -> [(leadDays: Int, date: Date)] {
        leadDays.compactMap { lead in
            guard let date = fireDate(for: expiration, leadDays: lead, calendar: calendar),
                  date > now else { return nil }
            return (lead, date)
        }
    }

    /// Schedules one reminder per lead time that hasn't already passed.
    ///
    /// - Returns: the scheduled reminders' identifiers and fire dates; empty when
    ///   none are due in the future or authorization was denied.
    static func scheduleExpirationReminders(merchant: String,
                                            expiration: Date) async -> [(id: String, fireDate: Date)] {
        let upcoming = upcomingFireDates(for: expiration)
        guard !upcoming.isEmpty, await requestAuthorization() else { return [] }

        let calendar = Calendar.current
        var scheduled: [(id: String, fireDate: Date)] = []
        for (lead, date) in upcoming {
            let content = UNMutableNotificationContent()
            content.title = "\(merchant) card expiring soon"
            let when = lead == 7 ? "in a week" : "in \(lead) days"
            content.body = "Your \(merchant) gift card expires \(when), on \(expiration.formatted(date: .abbreviated, time: .omitted)). Use it before it's gone."
            content.sound = .default

            let components = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: date)
            let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
            let id = UUID().uuidString
            do {
                try await UNUserNotificationCenter.current()
                    .add(UNNotificationRequest(identifier: id, content: content, trigger: trigger))
                scheduled.append((id, date))
            } catch {
                continue
            }
        }
        return scheduled
    }

    /// Cancels previously scheduled reminders.
    static func cancel(identifiers: [String]) {
        let ids = identifiers.filter { !$0.isEmpty }
        guard !ids.isEmpty else { return }
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: ids)
    }

    static func cancel(identifier: String) {
        cancel(identifiers: [identifier])
    }
}

/// Keeps a card's `Reminder` rows and pending notifications in step with its
/// expiration date, merchant name, and balance.
@MainActor
enum ReminderScheduler {
    /// Skipped during UI tests so the notification permission dialog doesn't
    /// interfere with automation.
    private static var isUITesting: Bool {
        ["UI_TESTING", "UI_TESTING_WITH_CARDS", "UI_TESTING_MOCK_SCAN", "UI_TESTING_CAMERA_DENIED"]
            .contains { CommandLine.arguments.contains($0) }
    }

    /// Cancels the card's existing reminders, then schedules fresh ones if it
    /// has an expiration date and money left on it.
    static func reschedule(for card: Card, context: ModelContext) {
        if isUITesting { return }

        cancelAll(for: card, context: context)

        guard let expiration = card.expirationDate, !card.isUsedUp else {
            try? context.save()
            return
        }
        let merchant = card.merchant?.displayName ?? "Gift"

        Task { @MainActor in
            let scheduled = await NotificationService.scheduleExpirationReminders(
                merchant: merchant, expiration: expiration)
            for item in scheduled {
                let reminder = Reminder(fireDate: item.fireDate, notificationId: item.id, card: card)
                context.insert(reminder)
                card.reminders.append(reminder)
            }
            try? context.save()
        }
    }

    /// Cancels and deletes every reminder on the card (e.g. once it's used up).
    static func cancelAll(for card: Card, context: ModelContext) {
        guard !card.reminders.isEmpty else { return }
        NotificationService.cancel(identifiers: card.reminders.map(\.notificationId))
        for reminder in card.reminders {
            context.delete(reminder)
        }
        card.reminders.removeAll()
    }
}
