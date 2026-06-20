import XCTest
import Vision
@testable import StorediOS

final class OCRExtractionServiceTests: XCTestCase {

    // MARK: - Card number

    func testCardNumberSpaceSeparated() {
        let result = OCRExtractionService.extractFromStrings(["4111 1111 1111 1111"])
        XCTAssertEqual(result.rawCardNumber, "4111111111111111")
    }

    func testCardNumberDashSeparated() {
        let result = OCRExtractionService.extractFromStrings(["4111-1111-1111-1111"])
        XCTAssertEqual(result.rawCardNumber, "4111111111111111")
    }

    func testCardNumberNoSeparator() {
        let result = OCRExtractionService.extractFromStrings(["4111111111111111"])
        XCTAssertEqual(result.rawCardNumber, "4111111111111111")
    }

    func testCardNumberTooShortIgnored() {
        let result = OCRExtractionService.extractFromStrings(["123456"])
        XCTAssertTrue(result.rawCardNumber.isEmpty)
    }

    // MARK: - Balance

    func testBalanceDollarSign() {
        let result = OCRExtractionService.extractFromStrings(["Balance: $45.00"])
        XCTAssertEqual(result.balance, 45.00)
    }

    func testBalanceWholeNumber() {
        let result = OCRExtractionService.extractFromStrings(["$100"])
        XCTAssertEqual(result.balance, 100.0)
    }

    func testBalanceNotPresent() {
        let result = OCRExtractionService.extractFromStrings(["Starbucks Gift Card"])
        XCTAssertNil(result.balance)
    }

    // MARK: - Expiry

    func testExpiryMMYY() {
        let result = OCRExtractionService.extractFromStrings(["EXP 12/26"])
        let comps = Calendar.current.dateComponents([.month, .year], from: result.expirationDate!)
        XCTAssertEqual(comps.month, 12)
        XCTAssertEqual(comps.year, 2026)
    }

    func testExpiryMMYYYY() {
        let result = OCRExtractionService.extractFromStrings(["Valid thru 03/2027"])
        let comps = Calendar.current.dateComponents([.month, .year], from: result.expirationDate!)
        XCTAssertEqual(comps.month, 3)
        XCTAssertEqual(comps.year, 2027)
    }

    func testExpiryNotPresent() {
        let result = OCRExtractionService.extractFromStrings(["Starbucks Gift Card $45"])
        XCTAssertNil(result.expirationDate)
    }

    // MARK: - Merchant

    func testMerchantLargestNonNumericBlock() {
        let result = OCRExtractionService.extractFromStrings([
            "Starbucks",
            "4111 1111 1111 1111",
            "$45.00",
            "12/26"
        ])
        XCTAssertEqual(result.merchantName, "Starbucks")
    }

    func testMerchantEmptyWhenAllNumeric() {
        let result = OCRExtractionService.extractFromStrings(["4111111111111111", "$45.00", "12/26"])
        XCTAssertTrue(result.merchantName.isEmpty)
    }

    // MARK: - Barcodes passthrough

    func testBarcodesPassedThrough() {
        let barcodes: [(symbology: Barcode.Symbology, value: String)] = [(.code128, "SBX-045")]
        let result = OCRExtractionService.extractFromStrings([], barcodes: barcodes)
        XCTAssertEqual(result.barcodes.count, 1)
        XCTAssertEqual(result.barcodes[0].symbology, .code128)
        XCTAssertEqual(result.barcodes[0].value, "SBX-045")
    }

    // MARK: - Symbology mapping

    func testSymbologyQR() {
        XCTAssertEqual(OCRExtractionService.symbology(from: .qr), .qr)
    }

    func testSymbologyCode128() {
        XCTAssertEqual(OCRExtractionService.symbology(from: .code128), .code128)
    }

    func testSymbologyUnknownFallback() {
        // gs1DataBarExpanded is a real VN type; maps to .unknown since we don't have a case for it
        XCTAssertEqual(OCRExtractionService.symbology(from: .gs1DataBarExpanded), .unknown)
    }

    // MARK: - Empty input

    func testEmptyInputReturnsBlankResult() {
        let result = OCRExtractionService.extractFromStrings([])
        XCTAssertTrue(result.merchantName.isEmpty)
        XCTAssertTrue(result.rawCardNumber.isEmpty)
        XCTAssertNil(result.balance)
        XCTAssertNil(result.expirationDate)
        XCTAssertTrue(result.barcodes.isEmpty)
    }
}
