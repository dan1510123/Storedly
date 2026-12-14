# Storedly — Build Log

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

---

## Stages 2–4 — shipped

- **Stage 2 (Camera/OCR import)**: VisionKit `DataScannerViewController` for live text + barcode, `OCRExtractionService` regex parsing, review screen, encrypted save into the vault stack.
- **Stage 3 (barcode + card states)**: full-brightness CoreImage barcode display; `Card.redemptionState` → scannable / numberOnly / physicalOnly with matching detail UI.
- **Stage 4 (reminders + widget)**: `NotificationService` schedules an expiry reminder 7 days out; `WidgetDataWriter` + `StoredlyWidget/` total-value widget (App Group; one manual Xcode target step documented in `StoredlyWidget/README.md`).

---

## Stage 5: Balance Management & Polish — 2026-06-20

**Status**: ✅ Builds clean — full suite 72 tests green

### What shipped

**Mark amount spent (US1)**
- `BalanceService.recordSpend` appends a negative `BalanceEvent`, recomputes the cached balance, and refreshes the widget total — balance stays event-sourced
- `MarkSpentView` sheet: amount entry + "Used it all", confirm disabled unless `0 < amount ≤ balance`, inline over-balance error
- `BalanceHistoryView`: reverse-chronological per-card event list
- `CardView` shows a muted, desaturated treatment + "USED" tag when `Card.isUsedUp`

**Face ID vault lock (US2)**
- `VaultLockController` (`ObservableObject`): `LAContext.evaluatePolicy(.deviceOwnerAuthentication)` (Face ID/Touch ID + passcode fallback); locks on cold launch and on background-return beyond a 30s grace window
- Locked state conditionally replaces the vault (not just an overlay) so card data is absent from the accessibility tree; a privacy cover hides content whenever the scene is inactive (app-switcher snapshot safe)
- Bypassed only under `UI_TESTING*`; `UI_TESTING_LOCKED` forces the lock screen for snapshots; `NSFaceIDUsageDescription` added

**Search (US3)**
- `.searchable` on the home view; `filteredCards` matches merchant name case/diacritic-insensitively (`localizedStandardContains`); empty-results state; clearing restores the vault

**Merchant detail (US4)**
- `MerchantGroupingService`: group by merchant, combined balance, soonest-to-expire selection
- `MerchantDetailView`: paged `TabView` carousel opening on the "Use first" card (soonest expiry), combined-balance header

### Testing
- `BalanceServiceTests` (spend math, overspend/zero rejection, used-up), `MerchantGroupingServiceTests` (grouping, combined balance, use-first incl. nil)
- `BalanceManagementUITests`: mark spent + history, used-all tag, overspend block, lock screen hides vault, search filter + empty state, merchant carousel + use-first badge
- Full regression: 72 tests, 0 failures

### Not yet built
- StoreKit 2 monetization (5-card free tier → $4.99 unlock) — entitlement placeholder only; tracked separately
- Card photo capture (`ImageAsset`) — deferred

---

## Post-Stage 5: Expiry & input polish — 2026-12-13

**Status**: ✅ Builds clean — 60 unit + 32 UI test cases green

### What shipped

**Money input that can't silently fail**
- `MoneyParser` replaces `Double(text)` in Review, Edit, and Mark Spent. Accepts `$45`, `45,00`, `1,250.50`, `1.250,50`; rejects garbage, negatives, `1.2.3`, and >2 decimals
- Previously "$45" or "45,00" saved a card with a $0 balance and no warning; now Save/Confirm stays disabled with an inline hint

**Expiry that matches what's printed on the card**
- OCR'd "MM/YY" now maps to the *last* day of the month (was the 1st — a month early)
- Stored expirations are normalized to the start of the day; `ExpiryService` owns day math (`daysUntil`, `expiringSoon`, relative labels)

**Reminders**
- Two reminders (30 and 7 days before) at 9:00 local instead of one at whatever time was stored (often midnight)
- Review and Edit share one `ReminderScheduler`; edits to date, merchant, or used-up state reschedule; spending a card to $0 cancels its reminders

**Expiring Soon on home**
- `ExpiringSoonSection` lists cards with a balance expiring in the next 30 days, soonest first; orange when ≤7 days; tap opens the card. Hidden during search and when nothing is due

**Platform**
- Deployment target lowered from iOS 26.2 to 26.0

### Testing
- `MoneyParserTests`, `ExpiryServiceTests` (end-of-month, day math, filtering/sorting, 9am fire dates, skipping past lead times); OCR test now asserts end-of-month
- UI: Expiring Soon section appears and opens the card (`UI_TESTING_EXPIRING_SOON`), absent when nothing is due; unparseable balance blocks Save
