import XCTest

final class BalanceManagementUITests: XCTestCase {
    var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    override func tearDownWithError() throws {
        app = nil
    }

    // MARK: - US1: Mark amount spent

    func testMarkSpentUpdatesBalance() throws {
        app = XCUIApplication()
        app.launchArguments = ["UI_TESTING_WITH_CARDS"]
        app.launch()

        let stack = app.otherElements["vault-card-stack"]
        XCTAssertTrue(stack.waitForExistence(timeout: 8))
        stack.tap()

        let markBtn = app.buttons["card-mark-spent-button"]
        XCTAssertTrue(markBtn.waitForExistence(timeout: 6))
        markBtn.tap()

        let field = app.textFields["mark-spent-amount-field"]
        XCTAssertTrue(field.waitForExistence(timeout: 4))
        field.tap()
        field.typeText("12.50")

        let confirm = app.buttons["mark-spent-confirm-button"]
        XCTAssertTrue(confirm.isEnabled, "Confirm should be enabled for a valid amount")
        confirm.tap()

        // Back on detail: a spent entry of 12.50 appears in the history.
        let spent = app.staticTexts.matching(NSPredicate(format: "label CONTAINS '12.50'"))
        XCTAssertTrue(spent.firstMatch.waitForExistence(timeout: 6),
                      "History should show the 12.50 deduction")

        attach(name: "us1-mark-spent")
    }

    func testUsedItAllMarksCardUsed() throws {
        app = XCUIApplication()
        app.launchArguments = ["UI_TESTING_WITH_CARDS"]
        app.launch()

        let stack = app.otherElements["vault-card-stack"]
        XCTAssertTrue(stack.waitForExistence(timeout: 8))
        stack.tap()

        app.buttons["card-mark-spent-button"].tap()
        XCTAssertTrue(app.buttons["mark-spent-used-all-button"].waitForExistence(timeout: 4))
        app.buttons["mark-spent-used-all-button"].tap()
        app.buttons["mark-spent-confirm-button"].tap()

        XCTAssertTrue(app.staticTexts["vault-card-used-tag"].waitForExistence(timeout: 6),
                      "Card should show the USED tag once fully spent")
        attach(name: "us1-used-all")
    }

    func testOverspendBlocked() throws {
        app = XCUIApplication()
        app.launchArguments = ["UI_TESTING_WITH_CARDS"]
        app.launch()

        let stack = app.otherElements["vault-card-stack"]
        XCTAssertTrue(stack.waitForExistence(timeout: 8))
        stack.tap()

        app.buttons["card-mark-spent-button"].tap()
        let field = app.textFields["mark-spent-amount-field"]
        XCTAssertTrue(field.waitForExistence(timeout: 4))
        field.tap()
        field.typeText("999")

        XCTAssertTrue(app.staticTexts["mark-spent-error"].waitForExistence(timeout: 4),
                      "Over-balance entry should show an error")
        XCTAssertFalse(app.buttons["mark-spent-confirm-button"].isEnabled,
                       "Confirm should be disabled when the amount exceeds the balance")
        attach(name: "us1-overspend")
    }

    // MARK: - US2: Vault lock

    func testLockScreenHidesVault() throws {
        app = XCUIApplication()
        // Seed cards AND force the locked state — cards must not be visible.
        app.launchArguments = ["UI_TESTING_WITH_CARDS", "UI_TESTING_LOCKED"]
        app.launch()

        XCTAssertTrue(app.otherElements["vault-lock-view"].waitForExistence(timeout: 8),
                      "Lock screen should be shown")
        XCTAssertTrue(app.buttons["vault-unlock-button"].exists,
                      "Unlock button should be present")
        XCTAssertFalse(app.otherElements["vault-card-stack"].exists,
                       "Card stack must not be visible while locked")
        attach(name: "us2-lock-screen")
    }

    // MARK: - US3: Search

    func testSearchFiltersByMerchant() throws {
        app = XCUIApplication()
        app.launchArguments = ["UI_TESTING_WITH_CARDS"]
        app.launch()

        XCTAssertTrue(app.otherElements["vault-card-stack"].waitForExistence(timeout: 8))

        let search = app.searchFields.firstMatch
        XCTAssertTrue(search.waitForExistence(timeout: 4))
        search.tap()
        search.typeText("Target")
        XCTAssertTrue(app.otherElements["vault-card-stack"].waitForExistence(timeout: 4),
                      "Matching merchant keeps the stack visible")

        // Clear and search for something with no matches.
        let clear = search.buttons.firstMatch
        if clear.exists { clear.tap() }
        search.typeText("zzzzz")
        XCTAssertTrue(app.otherElements["vault-search-empty"].waitForExistence(timeout: 4),
                      "No-match search shows the empty state")
        XCTAssertFalse(app.otherElements["vault-card-stack"].exists)

        if search.buttons.firstMatch.exists { search.buttons.firstMatch.tap() }
        XCTAssertTrue(app.otherElements["vault-card-stack"].waitForExistence(timeout: 4),
                      "Clearing search restores the full vault")
        attach(name: "us3-search")
    }

    // MARK: - US4: Merchant detail

    func testMerchantDetailUseFirst() throws {
        app = XCUIApplication()
        app.launchArguments = ["UI_TESTING_WITH_CARDS"]
        app.launch()

        let stack = app.otherElements["vault-card-stack"]
        XCTAssertTrue(stack.waitForExistence(timeout: 8))
        stack.tap()   // first card is Starbucks, which has multiple cards

        let openMerchant = app.buttons["card-open-merchant-button"]
        XCTAssertTrue(openMerchant.waitForExistence(timeout: 6),
                      "Open-merchant button appears for a multi-card merchant")
        openMerchant.tap()

        XCTAssertTrue(app.otherElements["merchant-detail-view"].waitForExistence(timeout: 6))
        XCTAssertTrue(app.staticTexts["merchant-combined-balance"].exists,
                      "Combined balance is shown")
        XCTAssertTrue(app.staticTexts["merchant-use-first-badge"].waitForExistence(timeout: 4),
                      "Soonest-to-expire card carries the Use first badge")
        attach(name: "us4-merchant-detail")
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
