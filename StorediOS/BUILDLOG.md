# Stored — Build Log

Portfolio artifact. Updated as features land.

---

## Stage 1: Card Vault + Home Screen — 2026-06-14

**Status**: ✅ Builds clean

### What shipped

**Data layer**
- Six SwiftData models: `Card`, `Merchant`, `Barcode`, `ImageAsset`, `Reminder`, `BalanceEvent`
- Event-sourced balance: `BalanceEvent.amountDelta` deltas, `Card.cachedBalance` as derived cache
- Field-level encryption: `Card.encryptedCardNumber` and `encryptedPIN` stored as AES-GCM ciphertext; symmetric key in iOS Keychain (`kSecAttrAccessibleWhenUnlockedThisDeviceOnly`)
- CloudKit sync: `ModelContainer` configured with `.automatic` CloudKit database (enable iCloud + CloudKit capability in Xcode to activate)
- `ImageAsset.data` uses `@Attribute(.externalStorage)` to stay under CloudKit's 1MB record limit

**Home screen**
- Empty state: copy "average household has $187 in unused gift cards", emerald SF Symbol icon
- Card stack: `ZStack` with 68pt peek between cards, correct Z-ordering via `.zIndex`
- Hero total: count-up animation via `withAnimation(.easeOut(duration: 1.5))` + `.contentTransition(.numericText())`; instant display when Reduce Motion is on
- Card face: merchant name (top-left), balance (top-right), last-4 digits (bottom-left), expiry (bottom-right); 18pt corner radius

**Merchant colors**
- `merchants.json`: 100+ US merchants bundled with brand hex colors
- `MerchantColorService`: dataset lookup by normalized name → deterministic HSL fallback (`hue = hash(name) % 360`, saturation 70%, brightness 65%)
- WCAG AA contrast: relative luminance calculation; black or white text at 4.5:1 threshold

**Design tokens**
- `DesignTokens.swift`: canvas (`#F2F2F7`), accent (`#0B6E4F`), `cardRadius` (18pt), `cardPeek` (68pt), money font (SF Pro Rounded, tabular numerals)

**Testing**
- `EncryptionServiceTests`: round-trip, ciphertext ≠ plaintext, tamper detection, empty string, Unicode
- `MerchantColorServiceTests`: known merchant lookup, case insensitivity, HSL determinism, empty name safety, WCAG AA validation
- `BalanceDerivationTests`: single event, multi-event sum, negative delta (spend), zero-balance card
- `HomeViewUITests`: empty vault state, card stack render, hero total, screenshot capture via `XCTAttachment`
- `CardAppearanceUITests`: card element existence, screenshot baseline

### Not yet built (next stages)
- Add Card flow (Stage 2: Camera/OCR import)
- Barcode scan view (Stage 3)
- Expiration reminders + WidgetKit (Stage 4)
- Balance management, Search, Face ID (Stage 5)
