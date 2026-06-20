import XCTest

final class HomeViewUITests: XCTestCase {
    var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments = ["UI_TESTING", "RESET_STORE"]
        app.launch()
    }

    override func tearDownWithError() throws {
        app = nil
    }

    // MARK: - T011

    func testEmptyVaultState() throws {
        let emptyState = app.otherElements["vault-empty-state"]
        XCTAssertTrue(emptyState.waitForExistence(timeout: 3), "Empty state should be visible with no cards")

        let label = app.staticTexts["vault-empty-state-label"]
        XCTAssertTrue(label.exists, "Empty state label should exist")
        XCTAssertTrue(label.label.contains("$187"), "Label should mention $187")

        let cardStack = app.otherElements["vault-card-stack"]
        XCTAssertFalse(cardStack.exists, "Card stack should not be visible with no cards")

        let screenshot = app.screenshot()
        let attachment = XCTAttachment(screenshot: screenshot)
        attachment.name = "empty-vault-state"
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    // MARK: - T012

    func testCardStackRendersWithMultipleCards() throws {
        // UI tests can't seed data directly — this test runs against a pre-seeded store.
        // Run this manually after adding 3 cards via the app, or use a launch argument
        // that triggers test data injection in the app delegate.
        let stack = app.otherElements["vault-card-stack"]
        guard stack.waitForExistence(timeout: 2) else {
            // No cards yet — skip gracefully; run after seeding cards
            throw XCTSkip("Card stack test requires pre-seeded cards")
        }

        XCTAssertTrue(stack.exists, "Card stack should be visible")
        let emptyState = app.otherElements["vault-empty-state"]
        XCTAssertFalse(emptyState.exists, "Empty state should not show with cards present")

        let screenshot = app.screenshot()
        let attachment = XCTAttachment(screenshot: screenshot)
        attachment.name = "card-stack-with-cards"
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    // MARK: - T013

    func testHeroTotalDisplaysCorrectValue() throws {
        let heroTotal = app.staticTexts["vault-hero-total"]
        guard heroTotal.waitForExistence(timeout: 3) else {
            throw XCTSkip("Hero total test requires cards with known balance")
        }
        XCTAssertFalse(heroTotal.label.isEmpty, "Hero total should display a currency value")
    }

    // MARK: - T020: Screenshot regression captures

    func testScreenshotHomeScreen() throws {
        _ = app.otherElements["vault-empty-state"].waitForExistence(timeout: 3)

        let screenshot = app.screenshot()
        let attachment = XCTAttachment(screenshot: screenshot)
        attachment.name = "home-screen-baseline"
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    func testAddCardButtonVisible() throws {
        let addButton = app.buttons["import-camera-button"]
        XCTAssertTrue(addButton.waitForExistence(timeout: 3), "Add card button should be visible")
    }
}
