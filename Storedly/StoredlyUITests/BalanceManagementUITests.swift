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
        openSingleCardDetail()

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
        openSingleCardDetail()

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
        openSingleCardDetail()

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

    // MARK: - Card stack tap targets

    func testTappingSecondCardOpensItsDetail() throws {
        app = XCUIApplication()
        app.launchArguments = ["UI_TESTING_WITH_CARDS"]
        app.launch()

        let secondCard = app.otherElements["vault-card-1"]
        XCTAssertTrue(secondCard.waitForExistence(timeout: 8))

        // The card's center is covered by the card stacked below-and-over it,
        // so tap the visible strip along its top edge.
        secondCard.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.25)).tap()

        XCTAssertTrue(app.navigationBars["Target"].waitForExistence(timeout: 6),
                      "Tapping the second card (Target) must open that card, not the first")
        attach(name: "stack-tap-second-card")
    }

    // MARK: - US4: Merchant detail

    func testMerchantDetailUseFirst() throws {
        app = XCUIApplication()
        app.launchArguments = ["UI_TESTING_WITH_CARDS"]
        app.launch()

        let stack = app.otherElements["vault-card-stack"]
        XCTAssertTrue(stack.waitForExistence(timeout: 8))
        // First stack entry is the Starbucks group (3 cards) — tapping it goes
        // straight to the swipeable merchant detail view.
        tapFirstCard()

        XCTAssertTrue(app.otherElements["merchant-detail-view"].waitForExistence(timeout: 6))
        XCTAssertTrue(app.staticTexts["merchant-combined-balance"].exists,
                      "Combined balance is shown")
        XCTAssertTrue(app.staticTexts["merchant-use-first-badge"].waitForExistence(timeout: 4),
                      "Soonest-to-expire card carries the Use first badge")
        attach(name: "us4-merchant-detail")
    }

    // MARK: - Helpers

    /// Opens the first stack entry (the Starbucks group — multiple cards, so
    /// this lands on the merchant detail pager). Wallet-style stacking covers
    /// each card's center with the card below it, so tap the visible top strip.
    // MARK: - Expiring soon

    func testExpiringSoonSectionOpensCard() throws {
        app = XCUIApplication()
        app.launchArguments = ["UI_TESTING_WITH_CARDS", "UI_TESTING_EXPIRING_SOON"]
        app.launch()

        let section = app.otherElements["vault-expiring-soon"]
        XCTAssertTrue(section.waitForExistence(timeout: 8),
                      "A card expiring in 5 days should surface in Expiring Soon")
        let row = section.buttons.matching(NSPredicate(format: "label CONTAINS 'Best Buy'")).firstMatch
        XCTAssertTrue(row.exists)
        XCTAssertTrue(row.label.contains("Expires in 5 days"), "Row label was: \(row.label)")
        attach(name: "Expiring Soon")

        row.tap()
        XCTAssertTrue(app.navigationBars["Best Buy"].waitForExistence(timeout: 6))
    }

    func testNoExpiringSoonSectionWhenNothingIsDue() throws {
        app = XCUIApplication()
        app.launchArguments = ["UI_TESTING_WITH_CARDS"]
        app.launch()

        XCTAssertTrue(app.otherElements["vault-card-stack"].waitForExistence(timeout: 8))
        XCTAssertFalse(app.otherElements["vault-expiring-soon"].exists)
    }

    // MARK: - Balance validation

    func testUnparseableBalanceBlocksSave() throws {
        app = XCUIApplication()
        app.launchArguments = ["UI_TESTING_MOCK_SCAN"]
        app.launch()

        let field = app.textFields["review-balance-field"]
        XCTAssertTrue(field.waitForExistence(timeout: 8))
        field.tap()
        field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 8))
        field.typeText("4.5.5")

        XCTAssertTrue(app.staticTexts["review-balance-invalid-hint"].waitForExistence(timeout: 4))
        XCTAssertFalse(app.buttons["review-save-button"].isEnabled,
                       "Save must stay disabled rather than storing a $0 balance")

        field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 8))
        field.typeText("45,50")
        XCTAssertTrue(app.buttons["review-save-button"].isEnabled, "\"45,50\" is a valid amount")
    }

    private func tapFirstCard() {
        let firstCard = app.otherElements["vault-card-0"]
        XCTAssertTrue(firstCard.waitForExistence(timeout: 4))
        firstCard.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.25)).tap()
    }

    /// Opens the card detail for Target — the second stack entry and a
    /// single-card merchant, so the tap goes straight to CardDetailView.
    private func openSingleCardDetail() {
        let card = app.otherElements["vault-card-1"]
        XCTAssertTrue(card.waitForExistence(timeout: 4))
        card.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.25)).tap()

        XCTAssertTrue(app.buttons["card-mark-spent-button"].waitForExistence(timeout: 6),
                      "Card detail should open for a single-card merchant")
    }

    private func attach(name: String) {
        let screenshot = app.screenshot()
        let attachment = XCTAttachment(screenshot: screenshot)
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
