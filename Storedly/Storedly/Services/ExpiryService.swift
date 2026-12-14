import Foundation

/// Expiration-date rules shared by import, reminders, and the home screen.
///
/// An expiration date is a *day*, stored as the start of that day: the card is
/// usable through the end of it.
enum ExpiryService {
    /// Cards expiring within this many days show in the home "Expiring Soon" list.
    static let soonWindowDays = 30

    /// Strips the time of day so comparisons and reminders work on whole days.
    static func normalized(_ date: Date, calendar: Calendar = .current) -> Date {
        calendar.startOfDay(for: date)
    }

    /// "MM/YY" on a card means valid through the end of that month, so map it
    /// to the month's last day rather than the 1st.
    static func endOfMonth(month: Int, year: Int, calendar: Calendar = .current) -> Date? {
        guard (1...12).contains(month),
              let firstOfMonth = calendar.date(from: DateComponents(year: year, month: month, day: 1)),
              let days = calendar.range(of: .day, in: .month, for: firstOfMonth) else { return nil }
        return calendar.date(from: DateComponents(year: year, month: month, day: days.count))
    }

    /// Whole days from today until the expiration day: 0 = expires today,
    /// negative = already expired.
    static func daysUntil(_ expiration: Date, now: Date = .now, calendar: Calendar = .current) -> Int {
        let today = calendar.startOfDay(for: now)
        let day = calendar.startOfDay(for: expiration)
        return calendar.dateComponents([.day], from: today, to: day).day ?? 0
    }

    /// Cards with money left that expire today or within the soon window,
    /// soonest first. Already-expired cards are left out.
    static func expiringSoon(_ cards: [Card], now: Date = .now, calendar: Calendar = .current) -> [Card] {
        cards
            .compactMap { card -> (Card, Int)? in
                guard !card.isUsedUp, let expiration = card.expirationDate else { return nil }
                let days = daysUntil(expiration, now: now, calendar: calendar)
                return (0...soonWindowDays).contains(days) ? (card, days) : nil
            }
            .sorted { $0.1 < $1.1 }
            .map(\.0)
    }

    /// Short relative label: "Expires today", "Expires tomorrow", "Expires in 12 days".
    static func relativeLabel(daysUntil days: Int) -> String {
        switch days {
        case ..<0: return "Expired"
        case 0:    return "Expires today"
        case 1:    return "Expires tomorrow"
        default:   return "Expires in \(days) days"
        }
    }
}
