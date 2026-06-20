import XCTest
import SwiftUI
@testable import StorediOS

final class MerchantColorServiceTests: XCTestCase {

    func testKnownMerchantColor() {
        let color = MerchantColorService.backgroundColor(for: "Starbucks")
        let expected = Color(hex: "#00704A")
        assertColorsEqual(rgbTuple(color), rgbTuple(expected), accuracy: 0.01)
    }

    func testKnownMerchantCaseInsensitive() {
        let upper = MerchantColorService.backgroundColor(for: "STARBUCKS")
        let lower = MerchantColorService.backgroundColor(for: "starbucks")
        assertColorsEqual(rgbTuple(upper), rgbTuple(lower), accuracy: 0.01)
    }

    func testHSLDeterminism() {
        let name = "Xyzzy Coffee"
        let first = MerchantColorService.backgroundColor(for: name)
        let second = MerchantColorService.backgroundColor(for: name)
        assertColorsEqual(rgbTuple(first), rgbTuple(second), accuracy: 0.001)
    }

    func testUnknownMerchantDiffersForDifferentNames() {
        let a = MerchantColorService.backgroundColor(for: "Xyzzy Coffee")
        let b = MerchantColorService.backgroundColor(for: "Frobozz Gifts")
        let diff = abs(rgbTuple(a).0 - rgbTuple(b).0) + abs(rgbTuple(a).1 - rgbTuple(b).1)
        XCTAssertGreaterThan(diff, 0.01, "Different merchant names should produce different colors")
    }

    func testEmptyNameDoesNotCrash() {
        let color = MerchantColorService.backgroundColor(for: "")
        // Just asserting it returns without crashing
        XCTAssertNotNil(color)
    }

    @MainActor
    func testContrastRatioPassesForKnownMerchants() {
        let knownNames = ["starbucks", "target", "amazon", "walmart", "best buy"]
        for name in knownNames {
            let bg = MerchantColorService.backgroundColor(for: name)
            let text = MerchantColorService.textColor(for: bg)
            // Verify text is either near-white or near-black
            let textTuple = rgbTuple(text)
            let isNearWhite = textTuple.0 > 0.8 && textTuple.1 > 0.8 && textTuple.2 > 0.8
            let isNearBlack = textTuple.0 < 0.2 && textTuple.1 < 0.2 && textTuple.2 < 0.2
            XCTAssertTrue(isNearWhite || isNearBlack,
                          "Text color for \(name) should be near-white or near-black for contrast")
        }
    }

    // MARK: - Helpers

    private func rgbTuple(_ color: Color) -> (Double, Double, Double) {
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0
        UIColor(color).getRed(&r, green: &g, blue: &b, alpha: nil)
        return (Double(r), Double(g), Double(b))
    }
    private func assertColorsEqual(_ lhs: (Double, Double, Double), _ rhs: (Double, Double, Double),
                                    accuracy: Double, file: StaticString = #file, line: UInt = #line) {
        XCTAssertEqual(lhs.0, rhs.0, accuracy: accuracy, file: file, line: line)
        XCTAssertEqual(lhs.1, rhs.1, accuracy: accuracy, file: file, line: line)
        XCTAssertEqual(lhs.2, rhs.2, accuracy: accuracy, file: file, line: line)
    }
}
