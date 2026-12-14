import XCTest
import SwiftData
@testable import Storedly

final class ExpiryServiceTests: XCTestCase {
    private var calendar: Calendar = {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = .current
        return cal
    }()

    private func date(_ y: Int, _ m: Int, _ d: Int, _ h: Int = 0) -> Date {
        calendar.date(from: DateComponents(year: y, month: m, day: d, hour: h))!
    }

    // MARK: - End of month

    func testEndOfMonth() {
        XCTAssertEqual(ExpiryService.endOfMonth(month: 12, year: 2026, calendar: calendar), date(2026, 12, 31))
        XCTAssertEqual(ExpiryService.endOfMonth(month: 4, year: 2027, calendar: calendar), date(2027, 4, 30))
        XCTAssertEqual(ExpiryService.endOfMonth(month: 2, year: 2028, calendar: calendar), date(2028, 2, 29))
        XCTAssertNil(ExpiryService.endOfMonth(month: 13, year: 2027, calendar: calendar))
    }

    // MARK: - Days until

    func testDaysUntilIgnoresTimeOfDay() {
        let now = date(2026, 12, 13, 23)
        XCTAssertEqual(ExpiryService.daysUntil(date(2026, 12, 13), now: now, calendar: calendar), 0)
        XCTAssertEqual(ExpiryService.daysUntil(date(2026, 12, 14), now: now, calendar: calendar), 1)
        XCTAssertEqual(ExpiryService.daysUntil(date(2026, 12, 10), now: now, calendar: calendar), -3)
    }

    func testRelativeLabel() {
        XCTAssertEqual(ExpiryService.relativeLabel(daysUntil: 0), "Expires today")
        XCTAssertEqual(ExpiryService.relativeLabel(daysUntil: 1), "Expires tomorrow")
        XCTAssertEqual(ExpiryService.relativeLabel(daysUntil: 12), "Expires in 12 days")
        XCTAssertEqual(ExpiryService.relativeLabel(daysUntil: -1), "Expired")
    }

    // MARK: - Expiring soon

    func testExpiringSoonFiltersAndSorts() throws {
        let container = try ModelContainer(
            for: Card.self, Merchant.self, Barcode.self, ImageAsset.self, Reminder.self, BalanceEvent.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        let context = ModelContext(container)
        let now = date(2026, 12, 13, 10)

        func card(expiresIn days: Int?, balance: Double) -> Card {
            let c = Card()
            context.insert(c)
            c.cachedBalance = balance
            c.expirationDate = days.map { calendar.date(byAdding: .day, value: $0, to: date(2026, 12, 13))! }
            return c
        }

        let in20 = card(expiresIn: 20, balance: 10)
        let today = card(expiresIn: 0, balance: 10)
        let in30 = card(expiresIn: 30, balance: 10)
        _ = card(expiresIn: 31, balance: 10)   // outside window
        _ = card(expiresIn: -1, balance: 10)   // already expired
        _ = card(expiresIn: 5, balance: 0)     // used up
        _ = card(expiresIn: nil, balance: 10)  // no expiry

        let result = ExpiryService.expiringSoon([in30, in20, today], now: now, calendar: calendar)
        XCTAssertEqual(result.map(\.id), [today.id, in20.id, in30.id])

        let all = try context.fetch(FetchDescriptor<Card>())
        XCTAssertEqual(ExpiryService.expiringSoon(all, now: now, calendar: calendar).count, 3)
    }

    // MARK: - Reminder timing

    func testReminderFiresAtNineAmLocal() {
        let expiration = date(2027, 1, 31, 15)
        let fire = NotificationService.fireDate(for: expiration, leadDays: 7, calendar: calendar)
        XCTAssertEqual(fire, date(2027, 1, 24, 9))
    }

    func testUpcomingFireDatesSkipsPastLeadTimes() {
        let expiration = date(2027, 1, 31)
        // 20 days out: the 30-day reminder is already past, the 7-day one isn't.
        let now = date(2027, 1, 11, 12)
        let upcoming = NotificationService.upcomingFireDates(for: expiration, now: now, calendar: calendar)
        XCTAssertEqual(upcoming.map(\.leadDays), [7])

        let early = NotificationService.upcomingFireDates(for: expiration, now: date(2026, 11, 1), calendar: calendar)
        XCTAssertEqual(early.map(\.leadDays), [30, 7])
        XCTAssertEqual(early.first?.date, date(2027, 1, 1, 9))
    }
}
