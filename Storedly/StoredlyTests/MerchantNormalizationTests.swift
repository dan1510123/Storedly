import XCTest
@testable import Storedly

final class MerchantNormalizationTests: XCTestCase {

    func testTrimsSurroundingWhitespace() {
        XCTAssertEqual(Merchant.normalizeDisplayName("  starbucks  "), "Starbucks")
        XCTAssertEqual(Merchant.normalizeDisplayName("\ttarget\n"), "Target")
    }

    func testCapitalizesFirstLetterOfEachWord() {
        XCTAssertEqual(Merchant.normalizeDisplayName("best buy"), "Best Buy")
        XCTAssertEqual(Merchant.normalizeDisplayName("molly moon"), "Molly Moon")
    }

    func testPreservesExistingCapitalization() {
        XCTAssertEqual(Merchant.normalizeDisplayName("IKEA"), "IKEA")
        XCTAssertEqual(Merchant.normalizeDisplayName("McDonald's"), "McDonald's")
    }

    func testCollapsesInnerWhitespaceRuns() {
        XCTAssertEqual(Merchant.normalizeDisplayName("best   buy"), "Best Buy")
    }

    func testEmptyAndWhitespaceOnlyStayEmpty() {
        XCTAssertEqual(Merchant.normalizeDisplayName(""), "")
        XCTAssertEqual(Merchant.normalizeDisplayName("   "), "")
    }
}
