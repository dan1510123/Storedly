import XCTest
@testable import Storedly

final class MoneyParserTests: XCTestCase {
    private let us = Locale(identifier: "en_US")
    private let de = Locale(identifier: "de_DE")

    func testPlainAmounts() {
        XCTAssertEqual(MoneyParser.parse("45", locale: us), 45)
        XCTAssertEqual(MoneyParser.parse("45.5", locale: us), 45.5)
        XCTAssertEqual(MoneyParser.parse("45.00", locale: us), 45)
        XCTAssertEqual(MoneyParser.parse(".75", locale: us), 0.75)
        XCTAssertEqual(MoneyParser.parse("  12.50 ", locale: us), 12.5)
    }

    func testCurrencySymbolsAreIgnored() {
        XCTAssertEqual(MoneyParser.parse("$45", locale: us), 45)
        XCTAssertEqual(MoneyParser.parse("$ 45.00", locale: us), 45)
        XCTAssertEqual(MoneyParser.parse("45.00 $", locale: us), 45)
        XCTAssertEqual(MoneyParser.parse("€20", locale: us), 20)
        XCTAssertEqual(MoneyParser.parse("USD 20", locale: us), 20)
    }

    func testCommaDecimalAcceptedInUSLocale() {
        XCTAssertEqual(MoneyParser.parse("45,00", locale: us), 45)
        XCTAssertEqual(MoneyParser.parse("45,5", locale: us), 45.5)
    }

    func testGroupingSeparators() {
        XCTAssertEqual(MoneyParser.parse("1,000", locale: us), 1000)
        XCTAssertEqual(MoneyParser.parse("1,250.50", locale: us), 1250.5)
        XCTAssertEqual(MoneyParser.parse("1.250,50", locale: us), 1250.5)
        XCTAssertEqual(MoneyParser.parse("1,000,000", locale: us), 1_000_000)
    }

    func testGermanLocale() {
        XCTAssertEqual(MoneyParser.parse("45,00", locale: de), 45)
        XCTAssertEqual(MoneyParser.parse("45,00 €", locale: de), 45)
        XCTAssertEqual(MoneyParser.parse("1.250,50", locale: de), 1250.5)
        // Pre-filled field text is always "45.00"-style; it must still parse.
        XCTAssertEqual(MoneyParser.parse("45.00", locale: de), 45)
    }

    func testRejectsNonAmounts() {
        XCTAssertNil(MoneyParser.parse("", locale: us))
        XCTAssertNil(MoneyParser.parse("   ", locale: us))
        XCTAssertNil(MoneyParser.parse("$", locale: us))
        XCTAssertNil(MoneyParser.parse("abc", locale: us))
        XCTAssertNil(MoneyParser.parse("45abc", locale: us))
        XCTAssertNil(MoneyParser.parse("-5", locale: us))
        XCTAssertNil(MoneyParser.parse("1.2.3", locale: us))
        XCTAssertNil(MoneyParser.parse("4.555", locale: us), "More than two decimal places is ambiguous")
        XCTAssertNil(MoneyParser.parse(".", locale: us))
    }

    func testEditingTextRoundTrips() {
        let text = MoneyParser.editingText(for: 78.5)
        XCTAssertEqual(text, "78.50")
        XCTAssertEqual(MoneyParser.parse(text, locale: us), 78.5)
        XCTAssertEqual(MoneyParser.parse(text, locale: de), 78.5)
    }
}
