import XCTest

final class ImportScreenshotTests: XCTestCase {
    var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    override func tearDownWithError() throws {
        app = nil
    }

    // MARK: - 01 Import button visible on empty vault

    func test01_ImportButtonVisible() throws {
        app = XCUIApplication()
        app.launchArguments = ["UI_TESTING"]
        app.launch()

        let importBtn = app.buttons["import-camera-button"]
        XCTAssertTrue(importBtn.waitForExistence(timeout: 6), "Import (+) button should be in nav bar")
        attach(name: "01-import-button-visible")
    }

    // MARK: - 02 Camera permission denied — fallback UI

    func test02_CameraPermissionDenied() throws {
        app = XCUIApplication()
        app.launchArguments = ["UI_TESTING", "UI_TESTING_CAMERA_DENIED"]
        app.launch()

        let importBtn = app.buttons["import-camera-button"]
        XCTAssertTrue(importBtn.waitForExistence(timeout: 6))
        importBtn.tap()

        let deniedView = app.otherElements["scanner-permission-denied-view"]
        XCTAssertTrue(deniedView.waitForExistence(timeout: 6),
                      "Permission denied view should appear when camera access is denied")

        XCTAssertTrue(app.buttons["scanner-open-settings-button"].exists,
                      "Open Settings button should be visible")
        XCTAssertTrue(app.buttons["scanner-enter-manually-button"].exists,
                      "Enter Manually button should be visible in denied state")

        attach(name: "02-camera-permission-denied")
    }

    // MARK: - 03 Mock scan — review screen pre-filled

    func test03_ReviewScreenPrefilled() throws {
        app = XCUIApplication()
        app.launchArguments = ["UI_TESTING_MOCK_SCAN"]
        app.launch()

        let reviewView = app.otherElements["card-review-view"]
        XCTAssertTrue(reviewView.waitForExistence(timeout: 8),
                      "Review screen should appear automatically with mock scan data")

        let merchantField = app.textFields["review-merchant-field"]
        XCTAssertTrue(merchantField.waitForExistence(timeout: 4))
        XCTAssertTrue(merchantField.value as? String == "Starbucks" ||
                      (merchantField.value as? String ?? "").contains("Starbucks"),
                      "Merchant field should be pre-filled with 'Starbucks'")

        XCTAssertTrue(app.otherElements["review-barcode-chip-0"].exists ||
                      app.staticTexts.matching(NSPredicate(format: "identifier BEGINSWITH 'review-barcode-chip'")).count > 0,
                      "At least one barcode chip should be visible")

        attach(name: "03-review-screen-prefilled")
    }

    // MARK: - 04 Save card — appears in vault stack

    func test04_SaveCardAppearsInVault() throws {
        app = XCUIApplication()
        app.launchArguments = ["UI_TESTING_MOCK_SCAN"]
        app.launch()

        let reviewView = app.otherElements["card-review-view"]
        XCTAssertTrue(reviewView.waitForExistence(timeout: 8))

        let saveBtn = app.buttons["review-save-button"]
        XCTAssertTrue(saveBtn.waitForExistence(timeout: 4))
        saveBtn.tap()

        let stack = app.otherElements["vault-card-stack"]
        XCTAssertTrue(stack.waitForExistence(timeout: 8),
                      "Card stack should appear after saving the imported card")

        XCTAssertTrue(app.otherElements["vault-card-0"].waitForExistence(timeout: 6),
                      "First card (newly imported) should be in the vault")

        attach(name: "04-card-saved-in-vault")
    }

    // MARK: - 05 Manual entry — blank form with disabled save

    func test05_ManualEntryBlankForm() throws {
        app = XCUIApplication()
        app.launchArguments = ["UI_TESTING"]
        app.launch()

        let importBtn = app.buttons["import-camera-button"]
        XCTAssertTrue(importBtn.waitForExistence(timeout: 6))
        importBtn.tap()

        // In UI_TESTING mode (no camera), scanner shows permission denied or scanner view
        // Tap Enter Manually button (present in both states)
        let manualBtn = app.buttons["scanner-enter-manually-button"]
        XCTAssertTrue(manualBtn.waitForExistence(timeout: 8),
                      "Enter Manually button should be accessible from scanner")
        manualBtn.tap()

        let reviewView = app.otherElements["card-review-view"]
        XCTAssertTrue(reviewView.waitForExistence(timeout: 6),
                      "Review screen should open in blank state for manual entry")

        let merchantField = app.textFields["review-merchant-field"]
        XCTAssertTrue(merchantField.waitForExistence(timeout: 4))
        XCTAssertTrue((merchantField.value as? String ?? "").isEmpty ||
                      merchantField.value as? String == merchantField.placeholderValue,
                      "Merchant field should be blank for manual entry")

        let saveBtn = app.buttons["review-save-button"]
        XCTAssertTrue(saveBtn.exists)
        XCTAssertFalse(saveBtn.isEnabled, "Save button should be disabled when merchant name is empty")

        attach(name: "05-manual-entry-blank")
    }

    // MARK: - 06 Barcode display — full screen

    func test06_BarcodeDisplay() throws {
        app = XCUIApplication()
        app.launchArguments = ["UI_TESTING_WITH_CARDS"]
        app.launch()

        let stack = app.otherElements["vault-card-stack"]
        XCTAssertTrue(stack.waitForExistence(timeout: 8), "Card stack should appear")

        // Tap the card stack to open card detail
        stack.tap()

        let barcodeBtn = app.buttons["card-show-barcode-button"]
        XCTAssertTrue(barcodeBtn.waitForExistence(timeout: 6),
                      "Show Barcode button should appear in card detail for cards with barcodes")
        barcodeBtn.tap()

        let displayView = app.otherElements["barcode-display-view"]
        XCTAssertTrue(displayView.waitForExistence(timeout: 6),
                      "Barcode display view should appear full-screen")

        XCTAssertTrue(app.images["barcode-image"].exists,
                      "Rendered barcode image should be visible")

        XCTAssertTrue(app.buttons["barcode-done-button"].exists,
                      "Done button should be present to dismiss barcode display")

        attach(name: "06-barcode-display")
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
