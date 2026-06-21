import XCTest
import SwiftData
@testable import StorediOS

final class BalanceServiceTests: XCTestCase {
    var container: ModelContainer!
    var context: ModelContext!

    override func setUpWithError() throws {
        container = try ModelContainer(
            for: Card.self, Merchant.self, Barcode.self, ImageAsset.self, Reminder.self, BalanceEvent.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
        context = ModelContext(container)
    }

    override func tearDownWithError() throws {
        container = nil
        context = nil
    }

    private func makeCard(balance: Double) -> Card {
        let card = Card(addedAt: .now)
        let event = BalanceEvent(amountDelta: balance, note: "Initial load", card: card)
        context.insert(card)
        context.insert(event)
        card.balanceEvents.append(event)
        card.recomputeBalance()
        return card
    }

    func testPartialSpendReducesBalance() {
        let card = makeCard(balance: 45.00)
        let result = BalanceService.recordSpend(amount: 12.50, on: card, context: context)
        guard case .success = result else { return XCTFail("expected success") }
        XCTAssertEqual(card.cachedBalance, 32.50, accuracy: 0.001)
        XCTAssertEqual(card.balanceEvents.count, 2, "a spend appends one event")
    }

    func testUsedItAllZeroesAndMarksUsed() {
        let card = makeCard(balance: 20.00)
        let result = BalanceService.recordSpend(amount: 20.00, on: card, context: context)
        guard case .success = result else { return XCTFail("expected success") }
        XCTAssertEqual(card.cachedBalance, 0, accuracy: 0.001)
        XCTAssertTrue(card.isUsedUp)
    }

    func testOverspendRejected() {
        let card = makeCard(balance: 10.00)
        let result = BalanceService.recordSpend(amount: 15.00, on: card, context: context)
        guard case .failure(.overspend) = result else { return XCTFail("expected overspend failure") }
        XCTAssertEqual(card.cachedBalance, 10.00, accuracy: 0.001, "balance unchanged on rejection")
        XCTAssertEqual(card.balanceEvents.count, 1, "no event appended on rejection")
    }

    func testZeroOrNegativeAmountRejected() {
        let card = makeCard(balance: 10.00)
        guard case .failure(.invalidAmount) = BalanceService.recordSpend(amount: 0, on: card, context: context)
        else { return XCTFail("expected invalidAmount for 0") }
        guard case .failure(.invalidAmount) = BalanceService.recordSpend(amount: -5, on: card, context: context)
        else { return XCTFail("expected invalidAmount for negative") }
        XCTAssertEqual(card.cachedBalance, 10.00, accuracy: 0.001)
    }
}
