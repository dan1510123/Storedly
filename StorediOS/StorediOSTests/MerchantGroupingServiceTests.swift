import XCTest
import SwiftData
@testable import StorediOS

final class MerchantGroupingServiceTests: XCTestCase {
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

    private func makeCard(merchant: Merchant, balance: Double, expiry: Date?) -> Card {
        let card = Card(addedAt: .now, merchant: merchant)
        card.cachedBalance = balance
        card.expirationDate = expiry
        context.insert(card)
        merchant.cards.append(card)
        return card
    }

    private func date(_ year: Int, _ month: Int) -> Date {
        Calendar.current.date(from: DateComponents(year: year, month: month))!
    }

    func testCardsForMerchantReturnsOnlyThatMerchant() {
        let starbucks = Merchant(displayName: "Starbucks")
        let target = Merchant(displayName: "Target")
        context.insert(starbucks); context.insert(target)
        _ = makeCard(merchant: starbucks, balance: 10, expiry: nil)
        _ = makeCard(merchant: starbucks, balance: 20, expiry: nil)
        _ = makeCard(merchant: target, balance: 5, expiry: nil)

        let all = (try? context.fetch(FetchDescriptor<Card>())) ?? []
        let grouped = MerchantGroupingService.cards(for: starbucks, in: all)
        XCTAssertEqual(grouped.count, 2)
        XCTAssertTrue(grouped.allSatisfy { $0.merchant?.id == starbucks.id })
    }

    func testCombinedBalanceSums() {
        let m = Merchant(displayName: "Starbucks"); context.insert(m)
        let c1 = makeCard(merchant: m, balance: 45, expiry: nil)
        let c2 = makeCard(merchant: m, balance: 25, expiry: nil)
        XCTAssertEqual(MerchantGroupingService.combinedBalance(of: [c1, c2]), 70, accuracy: 0.001)
    }

    func testUseFirstPicksSoonestExpiry() {
        let m = Merchant(displayName: "Starbucks"); context.insert(m)
        let later = makeCard(merchant: m, balance: 10, expiry: date(2027, 1))
        let soonest = makeCard(merchant: m, balance: 10, expiry: date(2026, 3))
        let noExpiry = makeCard(merchant: m, balance: 10, expiry: nil)
        let pick = MerchantGroupingService.useFirst(in: [later, soonest, noExpiry])
        XCTAssertEqual(pick?.id, soonest.id)
    }

    func testUseFirstNilWhenNoExpiry() {
        let m = Merchant(displayName: "Amazon"); context.insert(m)
        let c1 = makeCard(merchant: m, balance: 10, expiry: nil)
        let c2 = makeCard(merchant: m, balance: 20, expiry: nil)
        XCTAssertNil(MerchantGroupingService.useFirst(in: [c1, c2]))
    }
}
