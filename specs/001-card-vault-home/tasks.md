# Tasks: Card Vault + Home Screen

**Input**: Design documents from `specs/001-card-vault-home/`

**Prerequisites**: [plan.md](plan.md) · [spec.md](spec.md) · [research.md](research.md) · [data-model.md](data-model.md) · [contracts/ui-contracts.md](contracts/ui-contracts.md)

**Tests**: Included — UI regression tests with screenshot capture requested by user.

**Organization**: Tasks are grouped by user story to enable independent implementation and testing of each story.

## Format: `[ID] [P?] [Story] Description`

- **[P]**: Can run in parallel (different files, no dependencies)
- **[Story]**: User story this task belongs to ([US1], [US2], [US3])

---

## Phase 1: Setup

**Purpose**: Remove Xcode boilerplate and establish shared constants and resources.

- [x] T001 Delete placeholder content from `StorediOS/StorediOS/ContentView.swift` and `StorediOS/StorediOS/Item.swift` (will be replaced by HomeView and SwiftData models)
- [x] T002 [P] Create `StorediOS/StorediOS/DesignTokens.swift` — define `canvas (#F2F2F7)`, `accent (#0B6E4F)`, `cardRadius (18pt)`, and money-figure font (SF Pro Rounded, tabular numerals) as named constants
- [x] T003 [P] Create `StorediOS/StorediOS/Resources/merchants.json` — bundle ~100 US merchant brand colors in format `[{"name": "starbucks", "color": "#00704A"}, ...]`; include at minimum: Starbucks, Target, Amazon, Walmart, Best Buy, Apple, Nike, Sephora, Ulta, Home Depot, Lowe's, Chipotle, McDonald's, Subway, Dunkin', CVS, Walgreens, Gap, Old Navy, H&M, Zara, TJ Maxx, Marshalls, Dollar General, Dollar Tree, GameStop, Barnes & Noble, Bed Bath & Beyond, PetSmart, Petco, Nordstrom, Macy's, Kohl's, JCPenney, Bath & Body Works, Victoria's Secret, Foot Locker, DSW, Payless, Cheesecake Factory, Panera, Chili's, Olive Garden, Red Lobster, Outback, Texas Roadhouse, IHOP, Denny's, Cracker Barrel, Buffalo Wild Wings, Applebee's, Domino's, Pizza Hut, Papa John's, Taco Bell, Wendy's, Burger King, Chick-fil-A, Popeyes, KFC, Sonic, Dairy Queen, Baskin-Robbins, Jamba Juice, Smoothie King, GNC, Vitamin Shoppe, REI, Dick's Sporting Goods, Academy Sports, Bass Pro, Cabela's, Michaels, Hobby Lobby, Jo-Ann, Crate & Barrel, Pottery Barn, West Elm, IKEA, Restoration Hardware, Williams-Sonoma, Sur La Table, Pier 1, World Market, Tuesday Morning, Stein Mart, Neiman Marcus, Saks, Bloomingdale's, Lord & Taylor, Dillard's, Belk, Burlington, Ross, Five Below, Party City, Hallmark, Spencer's, Hot Topic, Urban Outfitters, Anthropologie, Free People, Express, Forever 21

---

## Phase 2: Foundational (Blocking Prerequisites)

**Purpose**: SwiftData models and CloudKit container — MUST complete before any user story.

**⚠️ CRITICAL**: No user story work can begin until this phase is complete.

- [x] T004 Configure `ModelContainer` in `StorediOS/StorediOS/StorediOSApp.swift` — include all six model types, set `cloudKitDatabase: .automatic`, delete the default Item-based container setup
- [x] T005 Create `StorediOS/StorediOS/Models/Card.swift` — `@Model` with `id: UUID`, `expirationDate: Date?`, `addedAt: Date`, `cachedBalance: Decimal`, optional relationships to Merchant/Barcode/ImageAsset/Reminder/BalanceEvent (all optional for CloudKit); `encryptedCardNumber: Data?` and `encryptedPIN: Data?` as raw ciphertext fields
- [x] T006 [P] Create `StorediOS/StorediOS/Models/Merchant.swift` — `@Model` with `id: UUID`, `name: String` (normalized), `displayName: String`, `brandColor: String?` (hex), inverse `cards: [Card]`
- [x] T007 [P] Create `StorediOS/StorediOS/Models/Barcode.swift` — `@Model` with `id: UUID`, `symbology: String` (one of: code128/code39/qr/pdf417/aztec), `value: String`, optional `card: Card?`
- [x] T008 [P] Create `StorediOS/StorediOS/Models/ImageAsset.swift` — `@Model` with `id: UUID`, `data: Data` marked `@Attribute(.externalStorage)`, `createdAt: Date`, optional `card: Card?`
- [x] T009 [P] Create `StorediOS/StorediOS/Models/Reminder.swift` — `@Model` with `id: UUID`, `fireDate: Date`, `notificationId: String`, optional `card: Card?`
- [x] T010 [P] Create `StorediOS/StorediOS/Models/BalanceEvent.swift` — `@Model` with `id: UUID`, `amountDelta: Decimal`, `note: String?`, `occurredAt: Date`, optional `card: Card?`; append-only invariant documented in comments

**Checkpoint**: Build must succeed with all six models before proceeding.

---

## Phase 3: User Story 1 — View Gift Card Vault (Priority: P1) 🎯 MVP

**Goal**: Home screen shows either a vertical overlapping card stack with animated hero total, or an empty state — depending on whether cards exist.

**Independent Test**: Launch with zero cards → empty state. Add cards via seed → stack visible, hero total animates to correct sum on launch.

### Tests for User Story 1

- [x] T011 [US1] Create `StorediOS/StorediOSUITests/HomeViewUITests.swift` — add `testEmptyVaultState`: reset container, launch app, assert `vault-empty-state` exists, assert `vault-card-stack` does NOT exist, assert `vault-empty-state-label` text contains "$187"
- [x] T012 [US1] Add `testCardStackRendersWithMultipleCards` to `HomeViewUITests.swift` — seed 3 cards via test helpers, launch, assert `vault-card-stack` exists, assert `vault-empty-state` absent, assert at least 3 card elements visible (`vault-card-0`, `vault-card-1`, `vault-card-2`)
- [x] T013 [US1] Add `testHeroTotalDisplaysCorrectValue` to `HomeViewUITests.swift` — seed cards with known total (e.g., $75.00), launch, wait for animation to settle (2s timeout), assert `vault-hero-total` label value equals "$75.00"
- [x] T020 [US1] Add `XCTAttachment` screenshot capture to `HomeViewUITests.swift` at: empty state render, card stack with 1 card, card stack with 3 cards

### Implementation for User Story 1

- [x] T014 [US1] Create `StorediOS/StorediOS/Views/EmptyVaultView.swift` — displays copy "average household has $187 in unused gift cards", accessibility identifier `vault-empty-state` on container, `vault-empty-state-label` on text, emerald accent color on any decorative element
- [x] T015 [US1] Create `StorediOS/StorediOS/Views/CardView.swift` — displays merchant name (top-left), balance (top-right), last 4 of card number or "••••" (bottom-left), expiration or "No expiry" (bottom-right); placeholder gray background for now; `cardRadius` from DesignTokens; accessibility identifiers `vault-card-{index}`, `card-merchant-{id}`, `card-balance-{id}`, `card-last4-{id}`, `card-expiry-{id}`
- [x] T016 [US1] Create `StorediOS/StorediOS/Views/CardStackView.swift` — `ZStack` with `ForEach(cards.enumerated())`, each card offset by `CGFloat(index) * 68`, `.zIndex(Double(count - index))`, container frame height = `cardHeight + CGFloat(max(count-1, 0)) * 68`; accessibility identifier `vault-card-stack`
- [x] T017 [US1] Create `StorediOS/StorediOS/Views/HomeView.swift` — `@Query` to fetch all cards, branch on `cards.isEmpty` to show `EmptyVaultView` or `CardStackView`; hero total label with accessibility identifier `vault-hero-total`; `vault-add-card-button` placeholder button
- [x] T018 [US1] Implement count-up animation in `HomeView.swift` — `@State var displayedTotal: Decimal = 0`, `@Environment(\.accessibilityReduceMotion)`, `.onAppear` triggers `withAnimation(.easeOut(duration: 1.2))` to animate `displayedTotal` from 0 to `cards.reduce(0) { $0 + $1.cachedBalance }`; when `reduceMotion` is true, set value directly
- [x] T019 [US1] Update `StorediOS/StorediOS/StorediOSApp.swift` to use `HomeView()` as root content view; remove `ContentView` and `Item` references; delete `Item.swift` and `ContentView.swift` stubs

**Checkpoint**: App launches, shows empty state or card stack. Hero total animates. All US1 UI tests pass.

---

## Phase 4: User Story 2 — Card Visual Identity (Priority: P2)

**Goal**: Every card displays its merchant's brand color (from dataset) or a deterministic HSL fallback; text is always WCAG AA contrast-compliant.

**Independent Test**: Add Starbucks card → green background, light text. Add unknown merchant → consistent derived color. Add two cards with same unknown merchant → identical background colors.

### Tests for User Story 2

- [x] T021 [P] [US2] Create `StorediOS/StorediOSTests/MerchantColorServiceTests.swift` — `testKnownMerchantColor`: "starbucks" → `#00704A`; `testHSLDeterminism`: unknown name returns same color on two calls; `testEmptyNameSafety`: no crash on empty string; `testContrastRatioPasses`: all 100 bundled colors produce text color with contrast ≥ 4.5:1 against background
- [x] T022 [P] [US2] Create `StorediOS/StorediOSUITests/CardAppearanceUITests.swift` — `testKnownMerchantBackgroundColor`: add Starbucks card, capture screenshot, assert `card-merchant-{id}` background matches expected green (use snapshot or color sampling); `testUnknownMerchantConsistentColor`: add two "Xyzzy Coffee" cards, compare background colors for equality

### Implementation for User Story 2

- [x] T023 [US2] Create `StorediOS/StorediOS/Services/MerchantColorService.swift` — `static func backgroundColor(for merchantName: String) -> Color`: (1) normalize name to lowercase/trimmed, (2) look up in loaded `merchants.json` dict, (3) if not found, compute `HSL(hue: abs(polynomialHash(name)) % 360, saturation: 0.65, lightness: 0.48)`; `static func textColor(for background: Color) -> Color`: compute WCAG 2.1 relative luminance, return `.black` if contrast vs black ≥ 4.5:1, else `.white`; load merchants.json once at first call (lazy static)
- [x] T024 [US2] Update `StorediOS/StorediOS/Views/CardView.swift` — replace placeholder gray background with `MerchantColorService.backgroundColor(for: card.merchant?.name ?? "")`, replace hardcoded text color with `MerchantColorService.textColor(for: background)`, apply to all four card labels

**Checkpoint**: All US2 unit and UI tests pass. Card colors are correct. Text passes WCAG AA on all cards.

---

## Phase 5: User Story 3 — Secure Card Data Storage (Priority: P3)

**Goal**: Card numbers and PINs are encrypted before any write to on-device storage; decrypted correctly for display; no plaintext sensitive data in any persisted record.

**Independent Test**: Add card with card number and PIN → inspect persisted record → ciphertext only. Decrypt and display → correct values surfaced.

### Tests for User Story 3

- [x] T025 [US3] Create `StorediOS/StorediOSTests/EncryptionServiceTests.swift` — `testRoundTrip`: encrypt then decrypt any string → identical; `testCiphertextDiffersFromPlaintext`: encrypted data ≠ UTF-8 input; `testTamperDetection`: modify sealed box bytes → decrypt throws; `testNilInputSafety`: nil card number → no crash, `encryptedCardNumber` remains nil on model

### Implementation for User Story 3

- [x] T026 [US3] Create `StorediOS/StorediOS/Services/EncryptionService.swift` — `static func encrypt(_ string: String) throws -> Data`: `AES.GCM.seal(data, using: vaultKey)` → `.combined`; `static func decrypt(_ data: Data) throws -> String`: `AES.GCM.open(SealedBox(combined: data), using: vaultKey)` → UTF-8 string; `private static var vaultKey: SymmetricKey`: read from Keychain tag `com.stored.vault.key`, generate and store if absent (`kSecAttrAccessibleWhenUnlockedThisDeviceOnly`)
- [x] T027 [US3] Update `StorediOS/StorediOS/Models/Card.swift` — confirm `encryptedCardNumber: Data?` and `encryptedPIN: Data?` are the only card-number/PIN fields; add computed property `var lastFour: String?` that reads `encryptedCardNumber`, decrypts, returns last 4 characters (used by CardView); do NOT add plaintext card number or PIN fields
- [x] T028 [US3] Update any card creation path (stub add-card button or test helper) to call `EncryptionService.encrypt()` on card number and PIN before assigning to model; update `CardView.swift` last-4 display to use `card.lastFour ?? "••••"`

**Checkpoint**: EncryptionService unit tests pass. Persisted card records contain only ciphertext. CardView displays correct last 4 digits.

---

## Phase 6: Polish & Cross-Cutting Concerns

- [x] T029 [P] Create `StorediOS/StorediOSTests/BalanceDerivationTests.swift` — `testSingleEvent`: one positive delta → cachedBalance equals delta; `testMultipleEvents`: sum of deltas; `testNegativeDelta`: spend event reduces balance; `testZeroBalance`: no events → $0.00, does NOT trigger empty state
- [x] T030 Run all validation scenarios from [quickstart.md](quickstart.md) — confirm all 6 scenarios pass on iPhone 15 Pro simulator; attach screenshot evidence to Xcode test results via `XCTAttachment`
- [x] T031 Begin running build write-up in `StorediOS/BUILDLOG.md` — document what shipped in Stage 1: models, encryption, home screen, merchant colors, tests; this is a portfolio deliverable

---

## Dependencies & Execution Order

### Phase Dependencies

- **Setup (Phase 1)**: No dependencies — start immediately; T002 and T003 are parallel
- **Foundational (Phase 2)**: Depends on Phase 1 completion; T006–T010 are parallel after T005
- **US1 (Phase 3)**: Depends on Foundational completion; test tasks T011–T013 are parallel; T014–T016 are parallel; T017–T019 sequential
- **US2 (Phase 4)**: Depends on Phase 3 completion (needs CardView to update); T021 and T022 are parallel; T023 before T024
- **US3 (Phase 5)**: Depends on Phase 3 (Card model exists); T025 before T026; T026 before T027; T027 before T028
- **Polish (Phase 6)**: Depends on Phases 3–5 complete

### Within Each User Story

- Models before services before views
- Tests written before or alongside implementation
- CardView updated after service exists (US2: T023 before T024)
- Encryption wired after model confirmed (US3: T026 before T027 before T028)

### Parallel Opportunities

```
Phase 1:  T002 ║ T003
Phase 2:  T004 → T005 → T006 ║ T007 ║ T008 ║ T009 ║ T010
Phase 3:  T011 ║ T012 ║ T013 → T014 ║ T015 ║ T016 → T017 → T018 → T019 → T020
Phase 4:  T021 ║ T022 → T023 → T024
Phase 5:  T025 → T026 → T027 → T028
Phase 6:  T029 ║ T030 → T031
```

---

## Implementation Strategy

### MVP First (User Story 1 Only)

1. Phase 1: Setup (T001–T003)
2. Phase 2: Foundational — all 6 models + CloudKit (T004–T010)
3. Phase 3: US1 — home screen, stack, animation (T011–T020)
4. **STOP and VALIDATE**: run `StorediOSUITests`, take screenshots
5. Continue to US2 and US3

### Incremental Delivery

1. Setup + Foundational → build green with all models
2. US1 → functional home screen; empty state and card stack work; tests pass
3. US2 → cards have correct merchant colors; contrast passes
4. US3 → encryption confirmed; no plaintext in storage
5. Polish → balance tests, build log, quickstart validated

---

## Notes

- [P] = different files, safe to run in parallel
- Accessibility identifiers from [contracts/ui-contracts.md](contracts/ui-contracts.md) MUST be set exactly as specified — UI tests depend on them
- Screenshots captured via `XCTAttachment(screenshot: app.screenshot())` in XCUITest; exported from Xcode's test report
- CloudKit requires an active iCloud account in the simulator for sync; local SwiftData works without it
- `BalanceEvent` records are append-only — never delete or update, only insert
- `Card.cachedBalance` must be recomputed after every `BalanceEvent` insert
