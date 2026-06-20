# Quickstart Validation Guide: Camera/OCR Import + Barcode Capture

**Feature**: 002-camera-ocr-import  
**Date**: 2026-06-14

---

## Prerequisites

- Xcode 26, iOS Simulator (iPhone 17 Pro, iOS 26.2) or physical iPhone with iOS 16+
- Project builds with `CODE_SIGNING_ALLOWED=NO` for simulator tests
- Camera is unavailable on simulator — UI tests use launch argument `UI_TESTING_IMPORT` to inject a mock `ScanResult` and bypass the live camera
- For physical device testing: camera permission granted

---

## Scenario 1: Empty Vault — Import Button Visible

**Launch**: `UI_TESTING` (empty vault)

```
xcodebuild test -scheme StorediOS -only-testing:StorediOSUITests/ImportScreenshotTests/test01_ImportButtonVisible
```

**Expected**: `import-camera-button` exists in the nav bar. Screenshot captured as `01-import-button`.

---

## Scenario 2: Camera Permission Denied — Fallback Shown

**Launch**: `UI_TESTING_CAMERA_DENIED`

```
xcodebuild test -scheme StorediOS -only-testing:StorediOSUITests/ImportScreenshotTests/test02_CameraPermissionDenied
```

**Expected**: `scanner-permission-denied-view` is visible. `scanner-open-settings-button` exists. `scanner-enter-manually-button` exists.

---

## Scenario 3: OCR Result — Review Screen Pre-Filled

**Launch**: `UI_TESTING_MOCK_SCAN` (injects a `ScanResult` with Starbucks/$45.00/barcode into the review screen directly)

```
xcodebuild test -scheme StorediOS -only-testing:StorediOSUITests/ImportScreenshotTests/test03_ReviewScreenPrefilled
```

**Expected**: `card-review-view` is visible. `review-merchant-field` value is "Starbucks". `review-balance-field` value is "45.00". `review-barcode-chip-0` exists. Screenshot captured as `03-review-prefilled`.

---

## Scenario 4: Save Flow — Card Appears in Vault

**Launch**: `UI_TESTING_MOCK_SCAN`

```
xcodebuild test -scheme StorediOS -only-testing:StorediOSUITests/ImportScreenshotTests/test04_SaveCardAppearsInVault
```

**Steps**:
1. Tap `review-save-button`
2. Wait for `vault-card-stack` to appear

**Expected**: `vault-card-stack` exists. `vault-card-0` exists (newly imported card at top). Screenshot captured as `04-card-saved-in-vault`.

---

## Scenario 5: Manual Entry — Blank Form

**Launch**: `UI_TESTING`

```
xcodebuild test -scheme StorediOS -only-testing:StorediOSUITests/ImportScreenshotTests/test05_ManualEntryBlankForm
```

**Steps**:
1. Tap `import-camera-button`
2. Tap `scanner-enter-manually-button`

**Expected**: `card-review-view` is visible. `review-merchant-field` value is empty. `review-save-button` is disabled. Screenshot as `05-manual-entry-blank`.

---

## Scenario 6: Barcode Display — Full-Screen Max Brightness

**Launch**: `UI_TESTING_WITH_CARDS` (uses existing 5-card seed; Starbucks card has a Code128 barcode seeded)

```
xcodebuild test -scheme StorediOS -only-testing:StorediOSUITests/ImportScreenshotTests/test06_BarcodeDisplay
```

**Steps**:
1. Navigate to the barcode display for the first seeded card
2. Verify `barcode-display-view` is visible
3. Verify `barcode-image` exists and `barcode-done-button` exists

**Expected**: `barcode-display-view` visible. `barcode-image` exists. Screenshot as `06-barcode-display`.

---

## Manual Device Validation (Physical iPhone)

For live OCR testing (simulator cannot use real camera):

1. Build and run on device.
2. Tap `import-camera-button`.
3. Hold a physical gift card up to the camera.
4. Verify merchant name, number, and balance are pre-filled in `card-review-view`.
5. Tap Save — confirm card appears in vault stack.
6. Open the card's barcode — confirm it scans with a retail barcode reader (e.g., a supermarket self-checkout).

---

## Data Model Reference

See [data-model.md](data-model.md) for entity fields and the `ScanResult` transient struct.

## Accessibility Identifiers Reference

See [contracts/ui-contracts.md](contracts/ui-contracts.md) for the full identifier table.
