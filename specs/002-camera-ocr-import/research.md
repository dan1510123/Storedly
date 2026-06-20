# Research: Camera/OCR Import + Barcode Capture

**Feature**: 002-camera-ocr-import  
**Date**: 2026-06-14

---

## Decision 1: Live Scanner API — DataScannerViewController vs AVCaptureSession + Vision

**Decision**: Use `DataScannerViewController` (VisionKit, iOS 16+).

**Rationale**: DataScannerViewController unifies live text recognition and barcode detection in a single view controller with minimal boilerplate. It simultaneously runs `VNRecognizeTextRequest` and `VNDetectBarcodesRequest` in one pass on the live camera feed. Since deployment target is iOS 26.2, it is always available. The alternative — wiring a custom `AVCaptureSession` with separate `VNRecognizeTextRequest` and `AVMetadataObjectsDelegate` — is ~300 lines of setup code for no user-visible benefit. UIKit usage is constitutionally permitted for camera input where SwiftUI has documented gaps.

**Alternatives considered**:
- `AVCaptureSession` + `VNRecognizeTextRequest`: Too much boilerplate; no advantage on iOS 16+.
- `AVCaptureSession` + `AVMetadataObjectsDelegate` (barcode only): Cannot simultaneously do text OCR.

**Integration**: Wrap `DataScannerViewController` in a `UIViewControllerRepresentable` to embed it in SwiftUI. The coordinator pattern receives `RecognizedItem` callbacks (`.text` and `.barCode` cases).

---

## Decision 2: OCR Field Extraction Strategy

**Decision**: Regex parsing on recognized text blocks from `DataScannerViewController` recognized items.

**Rationale**: `DataScannerViewController` returns `RecognizedItem.text` values with the raw strings. Post-processing with `Regex` (Swift 5.7+ Regex literals) extracts structured fields:
- **Card number**: `/\b\d{4}[ -]?\d{4}[ -]?\d{4}[ -]?\d{4}\b/` or shorter patterns (12–19 digit sequences). Last 4 extracted as suffix.
- **Balance**: `/\$\s?\d+(?:\.\d{2})?/` — dollar amounts.
- **Expiry**: `/\b(0[1-9]|1[0-2])\/(\d{2}|\d{4})\b/` — MM/YY or MM/YYYY.
- **Merchant**: The largest/topmost text block not matching number/date/balance patterns is treated as the merchant name candidate.

Confidence threshold: if no text block exceeds a minimum character length for a given field, the field is left blank rather than guessing.

**Alternatives considered**:
- ML model for field classification: Overkill; regular expressions are sufficient and fully on-device.
- `VNRecognizeTextRequest` directly: Requires manual AVCaptureSession; DataScannerViewController uses it internally anyway.

---

## Decision 3: Barcode Symbology Coverage

**Decision**: Accept all symbologies that `DataScannerViewController` supports natively.

**Rationale**: DataScannerViewController's barcode recognition covers: QR, Aztec, Code128, Code39, Code93, DataMatrix, EAN-8, EAN-13, GS1DataBar (and variants), ITF14, MicroPDF417, MicroQR, PDF417, UPC-E. This is a superset of the spec's required types. No custom detection code needed.

**Storage**: The `Barcode.symbology` field (existing `Symbology` enum) will be extended to cover all VisionKit-detected types. The raw `payloadStringValue` from `VNBarcodeObservation` is stored in `Barcode.value`.

**Alternatives considered**:
- Limiting to the spec's 5 types only: Unnecessary restriction; accepting all costs nothing.

---

## Decision 4: Barcode Rendering for Display

**Decision**: `CoreImage` CIFilter chain to generate barcode images from stored string values.

**Rationale**: CoreImage provides `CIFilter(name: "CICode128BarcodeGenerator")`, `CIFilter(name: "CIQRCodeGenerator")`, `CIFilter(name: "CIPDF417BarcodeGenerator")`, and `CIFilter(name: "CIAztecCodeGenerator")` for on-device rendering. The generated `CIImage` is converted to `UIImage` and displayed in a SwiftUI `Image`. This is 100% on-device, no internet required.

For symbologies without a dedicated CIFilter (Code39, EAN, UPC, etc.), fall back to rendering as a Code128 (the stored raw value is the same; Code128 is universally scannable by retail scanners).

**Alternatives considered**:
- Third-party barcode library: Violates Principle I (Native-First).
- Storing the barcode as a rendered image in ImageAsset: Redundant; regenerating from value is lossless and storage-efficient.

---

## Decision 5: Screen Brightness for Barcode Display

**Decision**: `UIScreen.main.brightness` set to `1.0` on appear; restore saved value on disappear.

**Rationale**: The constitution (Principle IV) and spec (FR-011, SC-003) both require full-brightness barcode display. `UIScreen.main.brightness` is the standard iOS API for this. Save the current brightness in a `@State` variable before setting, and restore it in `onDisappear`. This is a UIKit API but requires no UIViewControllerRepresentable — it can be called from SwiftUI `.onAppear`/`.onDisappear`.

**Alternatives considered**:
- Keeping current brightness: Barcodes may not scan in dim environments.
- Requesting "always on" display: Not needed; brightness restore on dismiss is cleaner.

---

## Decision 6: Review/Confirmation Screen Data Flow

**Decision**: Pass extracted fields as a `ScanResult` value type from the scanner to the review screen via a `@Binding` or SwiftUI `NavigationLink` with associated value.

**Rationale**: `DataScannerViewController` runs in a UIViewControllerRepresentable. When the user taps a "Use this card" action button, the coordinator calls back into SwiftUI with a `ScanResult` struct containing all extracted fields. The review screen receives this as initial state in `@State` properties and presents editable `TextField`s. No shared view model is needed — the data flows one-way from scanner to review.

```swift
struct ScanResult {
    var merchantName: String
    var rawCardNumber: String   // full digits; encrypted on save
    var balance: Double?
    var expirationDate: Date?
    var barcodes: [(symbology: Symbology, value: String)]
}
```

---

## Decision 7: Camera Permission Handling

**Decision**: Check `AVCaptureDevice.authorizationStatus` before presenting scanner; request permission if `.notDetermined`; show settings deep-link if `.denied` or `.restricted`.

**Rationale**: `DataScannerViewController` requires camera permission. If denied, present an informational view with a `UIApplication.openSettingsURLString` deep-link and a "Enter Manually" button. This satisfies FR-009 and the edge case in the spec.

**Privacy manifest**: `NSCameraUsageDescription` key must be present in `Info.plist` (Xcode 26 uses a Privacy manifest; this key maps to `NSPrivacyAccessedAPICategoryCamera`).

---

## Decision 8: Entitlement Gate on Save

**Decision**: Check card count vs. free tier limit (5 cards) before saving the imported card. If over limit, surface a StoreKit paywall sheet.

**Rationale**: Constitution Monetization section: "Every card-creation code path MUST check the current entitlement before proceeding." The import save button is a card-creation path. StoreKit 2 entitlement check is identical to what will be added to the manual add flow. The check is a query against `Transaction.currentEntitlement` or card count vs. 5-card free tier.

**Note**: Full StoreKit 2 integration is deferred to Stage 5. For this stage, implement the guard as a card-count check (`cards.count >= 5` → show paywall placeholder sheet). The placeholder sheet can be wired to real StoreKit in Stage 5 without changing the guard logic.
