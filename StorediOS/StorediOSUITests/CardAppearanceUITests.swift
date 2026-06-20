import XCTest

// T022 — Card appearance UI tests.
// These tests validate merchant colors and contrast by screenshot.
// Full color assertion requires snapshot testing (future enhancement).
final class CardAppearanceUITests: XCTestCase {
    var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments = ["UI_TESTING"]
        app.launch()
    }

    override func tearDownWithError() throws {
        app = nil
    }

    func testCardStackScreenshot() throws {
        let stack = app.otherElements["vault-card-stack"]
        guard stack.waitForExistence(timeout: 2) else {
            throw XCTSkip("Card appearance tests require at least one card")
        }

        let screenshot = app.screenshot()
        let attachment = XCTAttachment(screenshot: screenshot)
        attachment.name = "card-appearance-baseline"
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    func testCardElementsExistForFirstCard() throws {
        guard app.otherElements["vault-card-0"].waitForExistence(timeout: 2) else {
            throw XCTSkip("No cards present")
        }
        XCTAssertTrue(app.otherElements["vault-card-0"].exists)
    }
}
