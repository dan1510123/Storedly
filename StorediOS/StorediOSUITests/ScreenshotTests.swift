import XCTest

final class ScreenshotTests: XCTestCase {
    var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    override func tearDownWithError() throws {
        app = nil
    }

    // MARK: - 01 Empty vault

    func test01_EmptyVault() throws {
        app = XCUIApplication()
        app.launchArguments = ["UI_TESTING"]
        app.launch()

        let emptyState = app.otherElements["vault-empty-state"]
        XCTAssertTrue(emptyState.waitForExistence(timeout: 6), "Empty vault state should be visible")

        // Also confirm $187 copy is present
        let label = app.staticTexts["vault-empty-state-label"]
        XCTAssertTrue(label.exists, "Empty state copy with $187 should be visible")
        XCTAssertTrue(label.label.contains("$187"))

        attach(name: "01-empty-vault")
    }

    // MARK: - 02 Card stack (after seeding 5 dummy cards)

    func test02_CardStack() throws {
        app = XCUIApplication()
        app.launchArguments = ["UI_TESTING_WITH_CARDS"]
        app.launch()

        // Cards are seeded in .onAppear — wait for them to appear
        let stack = app.otherElements["vault-card-stack"]
        XCTAssertTrue(stack.waitForExistence(timeout: 8), "Card stack should appear after seeding")

        attach(name: "02-card-stack")
    }

    // MARK: - 03 Hero total (animated to $478.50)

    func test03_HeroTotal() throws {
        app = XCUIApplication()
        app.launchArguments = ["UI_TESTING_WITH_CARDS"]
        app.launch()

        let hero = app.staticTexts["vault-hero-total"]
        XCTAssertTrue(hero.waitForExistence(timeout: 8))

        // Let the count-up animation complete
        Thread.sleep(forTimeInterval: 2.0)

        XCTAssertFalse(hero.label.isEmpty, "Hero total should display a value")
        attach(name: "03-hero-total-animated")
    }

    // MARK: - 04 First card (Starbucks — green background)

    func test04_FirstCard() throws {
        app = XCUIApplication()
        app.launchArguments = ["UI_TESTING_WITH_CARDS"]
        app.launch()

        let stack = app.otherElements["vault-card-stack"]
        XCTAssertTrue(stack.waitForExistence(timeout: 8))

        let card = app.otherElements["vault-card-0"]
        XCTAssertTrue(card.exists, "First card (Starbucks) should be visible")

        attach(name: "04-first-card-starbucks")
    }

    // MARK: - 05 All five cards in the stack

    func test05_AllCardsVisible() throws {
        app = XCUIApplication()
        app.launchArguments = ["UI_TESTING_WITH_CARDS"]
        app.launch()

        let stack = app.otherElements["vault-card-stack"]
        XCTAssertTrue(stack.waitForExistence(timeout: 8))

        for i in 0..<5 {
            XCTAssertTrue(app.otherElements["vault-card-\(i)"].exists,
                          "vault-card-\(i) should be visible in the stack")
        }

        attach(name: "05-all-five-cards")
    }

    // MARK: - 06 Navigation bar with Add button

    func test06_AddCardButtonVisible() throws {
        app = XCUIApplication()
        app.launchArguments = ["UI_TESTING_WITH_CARDS"]
        app.launch()

        _ = app.otherElements["vault-card-stack"].waitForExistence(timeout: 8)

        // Toolbar button may appear in navigationBars or directly on app
        let addBtn = app.buttons["import-camera-button"]
            .firstMatch
        XCTAssertTrue(addBtn.waitForExistence(timeout: 4), "Add card (+) button should be in nav bar")

        attach(name: "06-nav-with-add-button")
    }

    // MARK: - Helper

    private func attach(name: String) {
        let screenshot = app.screenshot()
        let attachment = XCTAttachment(screenshot: screenshot)
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
