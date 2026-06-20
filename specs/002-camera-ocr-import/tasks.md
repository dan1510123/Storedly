# Tasks: Camera/OCR Import + Barcode Capture

**Input**: Design documents from `specs/002-camera-ocr-import/`

**Feature**: Stage 2 — Camera/OCR Import + Barcode Capture  
**Plan**: plan.md | **Spec**: spec.md | **Contracts**: contracts/ui-contracts.md

## Format: `[ID] [P?] [Story] Description`

- **[P]**: Can run in parallel (touches different files)
- **[US1/2/3]**: User story this task belongs to
- All paths relative to `StorediOS/`

---

## Phase 1: Setup

**Purpose**: Privacy manifest, enum extension, shared value type, launch arg wiring.

- [X] T001 Add `NSCameraUsageDescription` key to `StorediOS/StorediOS/Info.plist` (or Privacy manifest) with copy "Stored uses your camera to scan gift cards."
- [X] T002 Extend `Barcode.Symbology` enum in `StorediOS/StorediOS/Models/Barcode.swift` with all VisionKit types: `.code93`, `.dataMatrix`, `.ean8`, `.ean13`, `.gs1DataBar`, `.itf14`, `.microPDF417`, `.microQR`, `.upce`, `.unknown`
- [X] T003 Add `ScanResult` value type struct to a new file `StorediOS/StorediOS/Models/ScanResult.swift` with fields: `merchantName: String`, `rawCardNumber: String`, `balance: Double?`, `expirationDate: Date?`, `barcodes: [(symbology: Barcode.Symbology, value: String)]`
- [X] T004 Add `UI_TESTING_MOCK_SCAN` and `UI_TESTING_CAMERA_DENIED` launch argument handling in `StorediOS/StorediOS/StorediOSApp.swift` — store as environment flags readable by views

**Checkpoint**: Build passes. `Barcode.Symbology` compiles with new cases. `ScanResult` is importable.

---

## Phase 2: Foundational

**Purpose**: OCR extraction service — shared by US1 and US3; unit-testable in isolation.

- [X] T005 Create `StorediOS/StorediOS/Services/OCRExtractionService.swift` with `static func extract(from items: [RecognizedItem]) -> ScanResult` — parse `.text` items with Swift Regex for card number (12–19 digit sequences), balance (`$` + digits), expiry (MM/YY or MM/YYYY), merchant (largest non-numeric block); extract `.barCode` items mapping `VNBarcodeSymbology` to `Barcode.Symbology`
- [X] T006 [P] Write unit tests for `OCRExtractionService` in `StorediOS/StorediOSTests/OCRExtractionServiceTests.swift` — test card number regex, balance regex, expiry regex, merchant heuristic, barcode symbology mapping, empty input, partial input
- [X] T007 Create VisionKit-to-Symbology mapping helper in `OCRExtractionService.swift` — `static func symbology(from: VNBarcodeSymbology) -> Barcode.Symbology` covering all cases in the extended enum

**Checkpoint**: `OCRExtractionServiceTests` pass. Service is callable with mock `RecognizedItem` arrays.

---

## Phase 3: User Story 1 — Point-and-Capture OCR Import (P1) 🎯 MVP

**Goal**: User taps import, camera opens, card is scanned, review screen pre-fills, save drops card into vault stack.

**Independent Test**: Launch with `UI_TESTING_MOCK_SCAN` → `card-review-view` appears pre-filled → tap `review-save-button` → `vault-card-0` exists.

### Implementation

- [X] T008 [US1] Create `StorediOS/StorediOS/Views/CardScannerView.swift` as `UIViewControllerRepresentable` wrapping `DataScannerViewController` — configure with `.text` + `.barCode` recognizer types; `Coordinator` implements `DataScannerViewControllerDelegate.dataScanner(_:didAdd:allItems:)` with 0.5s debounce; exposes `onScanResult: (ScanResult) -> Void` and `onManualEntry: () -> Void` closures; shows "Use This Card" and "Enter Manually" action buttons in the scanner UI; reads `UI_TESTING_CAMERA_DENIED` flag to show `scanner-permission-denied-view` instead of live scanner
- [X] T009 [US1] Add camera permission pre-check in `CardScannerView` — check `AVCaptureDevice.authorizationStatus(for: .video)` on appear; if `.notDetermined` request permission; if `.denied` or `.restricted` show `scanner-permission-denied-view` with `scanner-open-settings-button` (opens `UIApplication.openSettingsURLString`) and `scanner-enter-manually-button`; if `.authorized` present `DataScannerViewController`
- [X] T010 [US1] Create `StorediOS/StorediOS/Views/CardReviewView.swift` — `@State` fields initialized from `ScanResult`; editable `TextField` for merchant, card number (masked `•••• XXXX` on blur), balance, expiry; horizontal scroll of read-only barcode chips (`review-barcode-chip-{n}`); `review-save-button` disabled when `merchantName.isEmpty`; `review-cancel-button` dismisses; entitlement guard checks `cards.count >= 5` and shows `review-limit-banner` if exceeded; apply all `accessibilityIdentifier` values from `contracts/ui-contracts.md`; when `UI_TESTING_MOCK_SCAN` is set, initialize with hardcoded `ScanResult(merchantName: "Starbucks", rawCardNumber: "4111111111111111", balance: 45.00, expirationDate: ..., barcodes: [(.code128, "SBX-045-2024")])`
- [X] T011 [US1] Implement save action in `CardReviewView` — look up or create `Merchant` by `merchantName` (case-insensitive `#Predicate`); `EncryptionService.encrypt(rawCardNumber)` → `card.encryptedCardNumber`; insert `Card`; insert `Barcode` records; if `balance != nil` insert `BalanceEvent(amountDelta: balance)` and call `card.recomputeBalance()`; `try context.save()`; dismiss sheet → home
- [X] T012 [US1] Wire import entry point in `StorediOS/StorediOS/Views/HomeView.swift` — add `@State private var showingImport = false`; change existing `vault-add-card-button` toolbar item (or add `import-camera-button` alongside it) to set `showingImport = true`; present `CardScannerView` as `.sheet`; on `onScanResult` transition to `CardReviewView` via `NavigationLink` or secondary sheet; on `onManualEntry` open `CardReviewView` with empty `ScanResult`

**Checkpoint**: Run `UI_TESTING_MOCK_SCAN` tests — `card-review-view` visible, save works, card appears in vault stack.

---

## Phase 4: User Story 2 — Barcode Scan + Full-Brightness Display (P2)

**Goal**: Barcodes detected in the same scan session are stored; tapping a card's barcode renders it full-screen at max brightness.

**Independent Test**: Seed a card with a Code128 barcode → navigate to barcode display → `barcode-display-view` exists with `barcode-image`.

### Implementation

- [X] T013 [US2] Create `StorediOS/StorediOS/Services/BarcodeRenderingService.swift` — `static func image(for barcode: Barcode, targetWidth: CGFloat) -> UIImage?` using CoreImage filters: `CIQRCodeGenerator` for `.qr`, `CIPDF417BarcodeGenerator` for `.pdf417`, `CIAztecCodeGenerator` for `.aztec`, `CIDataMatrixCodeGenerator` for `.dataMatrix`, `CICode128BarcodeGenerator` for all others (Code128, Code39, EAN, UPC, unknown); apply `CIAffineTransform` to scale to `targetWidth` with `CGInterpolationQuality.none`
- [X] T014 [P] [US2] Create `StorediOS/StorediOS/Views/BarcodeDisplayView.swift` — receives `Barcode`; on appear saves `UIScreen.main.brightness` then sets to `1.0`; on disappear restores; renders `BarcodeRenderingService.image(for:targetWidth:)` as full-width `Image`; shows `barcode-value-label` (raw value) and `barcode-symbology-label` (human-readable name); `barcode-done-button` dismisses; all `accessibilityIdentifier` from contracts
- [X] T015 [US2] Extend `StorediOS/StorediOS/TestSupport/DummyDataSeeder.swift` to add a `Barcode` record (symbology `.code128`, value `"SBX-045-2024"`) to the first seeded card (Starbucks) so `UI_TESTING_WITH_CARDS` can exercise the barcode display flow
- [X] T016 [US2] Add barcode display entry point — from card detail or card stack long-press (simplest: add a "Show Barcode" button visible when `card.barcodes.isEmpty == false`); present `BarcodeDisplayView` as `.fullScreenCover`; location: `StorediOS/StorediOS/Views/CardView.swift` or a new `CardDetailView.swift`

**Checkpoint**: `UI_TESTING_WITH_CARDS` — navigate to Starbucks card barcode → `barcode-display-view` visible, `barcode-image` exists.

---

## Phase 5: User Story 3 — Manual Entry Fallback (P3)

**Goal**: User bypasses camera and fills a blank form to add a card manually.

**Independent Test**: Tap `import-camera-button` → tap `scanner-enter-manually-button` → `card-review-view` visible with all fields blank and `review-save-button` disabled.

### Implementation

- [X] T017 [US3] Verify `CardReviewView` works with an empty `ScanResult` (all fields blank) — `review-save-button` must be disabled; `review-merchant-field` must accept input; save must work after user types a merchant name; this is primarily integration verification, not new code (US1 implementation should already cover it — confirm and fix if not)
- [X] T018 [US3] Confirm `scanner-enter-manually-button` in `CardScannerView` calls `onManualEntry` closure, which HomeView uses to present `CardReviewView` with `ScanResult()` (all defaults/empty) — add this wiring if not already done in T008/T012

**Checkpoint**: `test05_ManualEntryBlankForm` passes — blank form opens, save button disabled until merchant typed.

---

## Phase 6: UI Screenshot Tests

**Purpose**: Regression screenshots for all 6 import/barcode flows per quickstart.md.

- [X] T019 Create `StorediOS/StorediOSUITests/ImportScreenshotTests.swift` with 6 test methods:
  - `test01_ImportButtonVisible` — `UI_TESTING`, check `import-camera-button`, screenshot
  - `test02_CameraPermissionDenied` — `UI_TESTING_CAMERA_DENIED`, check `scanner-permission-denied-view`, `scanner-open-settings-button`, `scanner-enter-manually-button`, screenshot
  - `test03_ReviewScreenPrefilled` — `UI_TESTING_MOCK_SCAN`, check `card-review-view`, `review-merchant-field` value contains "Starbucks", `review-barcode-chip-0` exists, screenshot
  - `test04_SaveCardAppearsInVault` — `UI_TESTING_MOCK_SCAN`, tap `review-save-button`, wait for `vault-card-stack`, check `vault-card-0`, screenshot
  - `test05_ManualEntryBlankForm` — `UI_TESTING`, tap `import-camera-button`, tap `scanner-enter-manually-button`, check `review-merchant-field` empty, check `review-save-button` not enabled, screenshot
  - `test06_BarcodeDisplay` — `UI_TESTING_WITH_CARDS`, navigate to barcode display, check `barcode-display-view` and `barcode-image`, screenshot
- [X] T020 Run full UI test suite and confirm all 6 `ImportScreenshotTests` pass alongside existing 6 `ScreenshotTests` (12 total)

**Checkpoint**: 12/12 UI tests pass. Screenshots saved.

---

## Dependencies & Execution Order

### Phase Dependencies

- **Phase 1 (Setup)**: No dependencies — start immediately
- **Phase 2 (Foundational)**: Requires Phase 1
- **Phase 3 (US1)**: Requires Phase 2 — T005 (`OCRExtractionService`) must exist before `CardScannerView` can use it
- **Phase 4 (US2)**: Requires Phase 1 (Symbology enum extended). Can start in parallel with Phase 3 for `BarcodeRenderingService` (T013), but `BarcodeDisplayView` wiring (T016) needs card detail view from US1
- **Phase 5 (US3)**: Requires Phase 3 (US1) — manual entry reuses `CardReviewView`
- **Phase 6 (Tests)**: Requires Phases 3–5 complete and DummyDataSeeder extended (T015)

### Parallel Opportunities Within Phases

- T001, T002, T003, T004 (Phase 1) — all touch different files, fully parallel
- T006 (unit tests) — can be written in parallel with T005 implementation
- T013, T014 (US2) — `BarcodeRenderingService` and `BarcodeDisplayView` touch different files, parallel

---

## Implementation Strategy

### MVP (US1 Only — ~8 tasks)

1. Phase 1: T001–T004
2. Phase 2: T005–T007
3. Phase 3: T008–T012
4. Validate: `UI_TESTING_MOCK_SCAN` review screen works, card saves to vault

### Full Delivery

1. MVP complete
2. Add Phase 4 (US2): Barcode render + display + DummyDataSeeder extension
3. Add Phase 5 (US3): Confirm manual entry (likely free after US1)
4. Add Phase 6: Screenshot tests for all flows

---

## Notes

- `DataScannerViewController` requires `import VisionKit` — add to `CardScannerView.swift`
- `CIFilter` barcode generators require `import CoreImage` in `BarcodeRenderingService.swift`
- Camera unavailable in simulator — `UI_TESTING_MOCK_SCAN` bypasses scanner and opens `CardReviewView` directly
- `review-save-button` disabled state tested via `XCTAssertFalse(btn.isEnabled)` in XCUITest
- Card number field: display as `•••• \(lastFour)` on blur; clear to raw value on focus (standard pattern)
- Entitlement limit check in US1 is a card-count guard — full StoreKit wired in Stage 5
