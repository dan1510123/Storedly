import Foundation
import UserNotifications

/// Schedules local notifications that remind the user a gift card is about to expire.
enum NotificationService {
    /// How many days before the expiration date the reminder fires.
    static let defaultLeadDays = 7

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

    /// Schedules an expiration reminder `leadDays` before `expiration`.
    ///
    /// - Returns: the notification identifier if one was scheduled, or `nil`
    ///   when the reminder date is already in the past or authorization was denied.
    @discardableResult
    static func scheduleExpirationReminder(
        merchant: String,
        expiration: Date,
        leadDays: Int = defaultLeadDays
    ) async -> String? {
        let calendar = Calendar.current
        let fireDate = calendar.date(byAdding: .day, value: -leadDays, to: expiration) ?? expiration
        guard fireDate > Date() else { return nil }

        guard await requestAuthorization() else { return nil }

        let content = UNMutableNotificationContent()
        content.title = "\(merchant) card expiring soon"
        content.body = "Your \(merchant) gift card expires \(expiration.formatted(date: .abbreviated, time: .omitted)). Use it before it's gone."
        content.sound = .default

        let components = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: fireDate)
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
        let id = UUID().uuidString
        let request = UNNotificationRequest(identifier: id, content: content, trigger: trigger)

        do {
            try await UNUserNotificationCenter.current().add(request)
            return id
        } catch {
            return nil
        }
    }

    /// Cancels a previously scheduled reminder.
    static func cancel(identifier: String) {
        guard !identifier.isEmpty else { return }
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [identifier])
    }
}
