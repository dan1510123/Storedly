# UI Accessibility Contracts: Camera/OCR Import + Barcode Capture

**Feature**: 002-camera-ocr-import  
**Date**: 2026-06-14

All `accessibilityIdentifier` values below are binding contracts used by XCUITest. Any rename must update both the view and this document.

---

## Import Entry Point (HomeView)

| Element | Type | Identifier | Notes |
|---|---|---|---|
| Import / camera button | Button | `import-camera-button` | In nav bar; replaces or supplements `vault-add-card-button` |

---

## Camera Scanner Screen (CardScannerView)

| Element | Type | Identifier | Notes |
|---|---|---|---|
| Scanner live view container | View | `card-scanner-view` | The UIViewControllerRepresentable wrapper |
| "Enter Manually" button | Button | `scanner-enter-manually-button` | Always visible below viewfinder |
| Camera permission denied banner | View | `scanner-permission-denied-view` | Shown when camera access is denied |
| "Open Settings" button | Button | `scanner-open-settings-button` | Shown inside permission denied view |

---

## Review / Confirmation Screen (CardReviewView)

| Element | Type | Identifier | Notes |
|---|---|---|---|
| Review screen root | View | `card-review-view` | Top-level container |
| Merchant name field | TextField | `review-merchant-field` | Pre-filled from OCR or blank |
| Card number field | TextField | `review-card-number-field` | Pre-filled from OCR or blank; masked on blur |
| Balance field | TextField | `review-balance-field` | Pre-filled from OCR or blank |
| Expiry date field | TextField / DatePicker | `review-expiry-field` | Pre-filled from OCR or blank |
| Detected barcode chip (per barcode) | View | `review-barcode-chip-{n}` | n=0,1,2… shown as read-only tags |
| Save button | Button | `review-save-button` | Disabled if merchant name is empty |
| Cancel button | Button | `review-cancel-button` | Discards scan, returns to home |
| Entitlement limit banner | View | `review-limit-banner` | Shown when free tier (5 cards) is reached |

---

## Barcode Display Screen (BarcodeDisplayView)

| Element | Type | Identifier | Notes |
|---|---|---|---|
| Barcode display root | View | `barcode-display-view` | Full-screen, max brightness |
| Rendered barcode image | Image | `barcode-image` | CoreImage-generated |
| Barcode raw value label | Text | `barcode-value-label` | Human-readable value below image |
| Symbology label | Text | `barcode-symbology-label` | e.g., "QR Code", "Code 128" |
| Done / dismiss button | Button | `barcode-done-button` | Restores brightness and dismisses |

---

## Notes

- `card-scanner-view` wraps a `DataScannerViewController`; XCUITest cannot interact with its internals, but can detect the container element.
- Barcode chip identifiers use zero-based index matching insertion order (first detected barcode = `review-barcode-chip-0`).
- `review-save-button` disabled state must be testable via `XCTAssertFalse(saveBtn.isEnabled)`.
