import XCTest
import Vision
import UIKit
@testable import Storedly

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
        let comps = Calendar.current.dateComponents([.day, .month, .year], from: result.expirationDate!)
        XCTAssertEqual(comps.month, 12)
        XCTAssertEqual(comps.year, 2026)
        XCTAssertEqual(comps.day, 31, "MM/YY means valid through the end of the month")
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

    // MARK: - Image extraction

    func testExtractFromImage() {
        let expectation = self.expectation(description: "OCR Image Extraction")
        let textToDraw = "Starbucks\n4111 1111 1111 1111\n$45.00\n12/26"
        let image = createTestImage(with: textToDraw)

        OCRExtractionService.extract(from: image) { result in
            XCTAssertEqual(result.merchantName, "Starbucks")
            XCTAssertEqual(result.rawCardNumber, "4111111111111111")
            XCTAssertEqual(result.balance, 45.00)
            XCTAssertNotNil(result.expirationDate)
            if let date = result.expirationDate {
                let comps = Calendar.current.dateComponents([.month, .year], from: date)
                XCTAssertEqual(comps.month, 12)
                XCTAssertEqual(comps.year, 2026)
            }
            expectation.fulfill()
        }

        waitForExpectations(timeout: 5.0)
    }

    private func createTestImage(with text: String) -> UIImage {
        let size = CGSize(width: 400, height: 200)
        let renderer = UIGraphicsImageRenderer(size: size)
        let image = renderer.image { context in
            UIColor.white.setFill()
            context.fill(CGRect(origin: .zero, size: size))

            let attributes: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: 18),
                .foregroundColor: UIColor.black
            ]

            let string = NSAttributedString(string: text, attributes: attributes)
            string.draw(in: CGRect(x: 10, y: 10, width: 380, height: 180))
        }
        return image
    }
}
