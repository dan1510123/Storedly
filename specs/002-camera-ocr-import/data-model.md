# Data Model: Camera/OCR Import + Barcode Capture

**Feature**: 002-camera-ocr-import  
**Date**: 2026-06-14

No new SwiftData entities are introduced. This feature writes to the existing canonical model.

---

## Existing Entities Used (no schema changes)

### Card
Used as the primary output of the import flow.

| Field | Type | Notes |
|---|---|---|
| `encryptedCardNumber` | `Data?` | OCR-extracted card number, encrypted via `EncryptionService` before save |
| `expirationDate` | `Date?` | Parsed from OCR-extracted expiry string |
| `cachedBalance` | `Double` | Set from `BalanceEvent` after save (existing derivation) |
| `merchant` | `Merchant?` | Looked up or created by name from OCR extraction |
| `barcodes` | `[Barcode]` | One or more Barcode records from camera scan |
| `balanceEvents` | `[BalanceEvent]` | Single event seeded if balance is extracted |

### Merchant
Existing entity, no changes. Looked up case-insensitively by `name`; created if no match found.

### Barcode
Existing entity. The `symbology` enum will be **extended** (additive, non-breaking) to cover all VisionKit-detected types.

| Field | Type | Notes |
|---|---|---|
| `symbology` | `Symbology` (enum) | Extended to add new cases — see below |
| `value` | `String` | Raw `payloadStringValue` from `VNBarcodeObservation` |
| `card` | `Card?` | Inverse relationship to owning Card |

### BalanceEvent
Existing entity, no changes. A single `BalanceEvent` with `amountDelta = extractedBalance` is inserted if OCR extracts a balance value.

---

## Enum Extension: `Barcode.Symbology`

The existing `Symbology` enum is extended with all VisionKit-supported types. New cases are additive and do not affect existing stored data.

```
// Existing (already in Stage 1)
case code128
case qr
case pdf417
case aztec
case code39

// New cases added in Stage 2
case code93
case dataMatrix
case ean8
case ean13
case gs1DataBar
case itf14
case microPDF417
case microQR
case upce
case unknown     // fallback for future symbologies
```

---

## Transient Value Type: `ScanResult`

Not a SwiftData model — a plain Swift struct used to pass data from the scanner to the review screen. Not persisted.

```
struct ScanResult {
    var merchantName: String = ""
    var rawCardNumber: String = ""      // plaintext; encrypted on save only
    var balance: Double? = nil
    var expirationDate: Date? = nil
    var barcodes: [(symbology: Barcode.Symbology, value: String)] = []
}
```

---

## Invariants

- `rawCardNumber` in `ScanResult` is NEVER written to SwiftData. Only `EncryptionService.encrypt(rawCardNumber)` result is written to `Card.encryptedCardNumber`.
- A `Barcode` record is only inserted if `VNBarcodeObservation.payloadStringValue` is non-nil and non-empty.
- If balance extraction fails or no balance is printed, no `BalanceEvent` is inserted. `Card.cachedBalance` remains `0.0`.
- Multiple barcodes on one card are stored as multiple `Barcode` records on the same `Card`.
