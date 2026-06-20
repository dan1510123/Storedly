import XCTest
import SwiftData
@testable import StorediOS

@MainActor
final class BalanceDerivationTests: XCTestCase {
    var container: ModelContainer!

    override func setUpWithError() throws {
        let schema = Schema([Card.self, Merchant.self, Barcode.self,
                             ImageAsset.self, Reminder.self, BalanceEvent.self])
        container = try ModelContainer(for: schema,
                                       configurations: ModelConfiguration(isStoredInMemoryOnly: true))
    }

    override func tearDownWithError() throws {
        container = nil
    }

    func testSinglePositiveEvent() {
        let ctx = container.mainContext
        let card = Card()
        ctx.insert(card)
        let event = BalanceEvent(amountDelta: 50.0, card: card)
        ctx.insert(event)
        card.balanceEvents.append(event)
        card.recomputeBalance()
        XCTAssertEqual(card.cachedBalance, 50.0, accuracy: 0.001)
    }

    func testMultipleEvents() {
        let ctx = container.mainContext
        let card = Card()
        ctx.insert(card)
        for delta in [100.0, -25.0, -10.0] {
            let event = BalanceEvent(amountDelta: delta, card: card)
            ctx.insert(event)
            card.balanceEvents.append(event)
        }
        card.recomputeBalance()
        XCTAssertEqual(card.cachedBalance, 65.0, accuracy: 0.001)
    }

    func testNegativeDeltaReducesBalance() {
        let ctx = container.mainContext
        let card = Card()
        ctx.insert(card)
        let load = BalanceEvent(amountDelta: 30.0, card: card)
        let spend = BalanceEvent(amountDelta: -12.50, card: card)
        ctx.insert(load)
        ctx.insert(spend)
        card.balanceEvents.append(contentsOf: [load, spend])
        card.recomputeBalance()
        XCTAssertEqual(card.cachedBalance, 17.50, accuracy: 0.001)
    }

    func testZeroBalanceNoEventsDoesNotTriggerEmptyState() {
        let ctx = container.mainContext
        let card = Card()
        ctx.insert(card)
        card.recomputeBalance()
        XCTAssertEqual(card.cachedBalance, 0.0, accuracy: 0.001)
        // A card with $0 balance is still a card — empty state only shows with NO cards
        XCTAssertNotNil(card.id)
    }
}
