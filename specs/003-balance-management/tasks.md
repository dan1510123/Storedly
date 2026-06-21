# Tasks: Balance Management & Polish

**Input**: Design documents from `specs/003-balance-management/`

**Feature**: Stage 5 — Balance Management & Polish
**Plan**: plan.md | **Spec**: spec.md | **Data model**: data-model.md | **Contracts**: contracts/ui-contracts.md

## Format: `[ID] [P?] [Story] Description`

- **[P]**: Can run in parallel (touches different files, no dependency on incomplete tasks)
- **[US1/2/3/4]**: User story this task belongs to
- All paths relative to repo root.

---

## Phase 1: Setup

**Purpose**: Privacy manifest entry, launch-argument wiring, and test seed data shared across stories.

- [X] T001 Add `NSFaceIDUsageDescription` key to `StorediOS/StorediOS/Info.plist` with copy "Stored uses Face ID to keep your gift cards private."
- [X] T002 Add launch-argument handling in `StorediOS/StorediOS/StorediOSApp.swift`: treat any `UI_TESTING*` arg as "bypass vault lock" and recognize a new `UI_TESTING_LOCKED` arg that forces the locked state; expose as flags readable by `VaultLockController`/`HomeView`.
- [X] T003 Extend `StorediOS/StorediOS/TestSupport/DummyDataSeeder.swift` to seed: non-zero balances via `BalanceEvent`s on each card, at least one merchant with 3 cards having **different** expiration dates, and one card with no expiration date (for the no-badge case).

**Checkpoint**: App builds. Seed produces multi-card merchant + non-zero balances under `UI_TESTING_WITH_CARDS`.

---

## Phase 2: Foundational

**Purpose**: Model-level additions shared by multiple stories. MUST complete before story phases.

- [X] T004 In `StorediOS/StorediOS/Models/BalanceEvent.swift`, ensure additive fields exist for history: `timestamp: Date` (default `.now`) and `note: String` (default ""); no migration (in-development store).
- [X] T005 In `StorediOS/StorediOS/Models/Card.swift`, add derived `var isUsedUp: Bool { cachedBalance <= 0 }` (no stored field).

**Checkpoint**: Build passes; `BalanceEvent.timestamp` and `Card.isUsedUp` are available.

---

## Phase 3: User Story 1 — Mark an Amount Spent (P1) 🎯 MVP

**Goal**: From card detail, record a spend (or "Used it all"); balance, home total, and history update immediately; overspend is blocked.

**Independent Test**: Launch `UI_TESTING_WITH_CARDS` → open a card → `card-mark-spent-button` → enter amount → confirm → card balance + hero total drop, `-amount` row in `card-history-section`.

### Implementation

- [X] T006 [US1] Create `StorediOS/StorediOS/Services/BalanceService.swift` with `enum SpendError { case invalidAmount, overspend }` and `static func recordSpend(amount: Double, on card: Card, context: ModelContext) -> Result<Void, SpendError>`: validate `0 < amount <= card.cachedBalance`; on success insert `BalanceEvent(amountDelta: -amount, note: "Spent")`, append, `card.recomputeBalance()`, `try context.save()`, then `WidgetDataWriter.update(total:count:)`.
- [X] T007 [P] [US1] Write `StorediOS/StorediOSTests/BalanceServiceTests.swift`: partial spend reduces balance, "used it all" (amount == balance) → 0 and `isUsedUp`, overspend rejected, zero/negative amount rejected, history row count increments.
- [X] T008 [US1] Create `StorediOS/StorediOS/Views/MarkSpentView.swift` sheet: `mark-spent-view`, `mark-spent-amount-field` (decimalPad), `mark-spent-used-all-button` (prefills `card.cachedBalance`), `mark-spent-confirm-button` (disabled unless `0 < amount <= balance`), `mark-spent-error` on over-balance entry; confirm calls `BalanceService.recordSpend`.
- [X] T009 [P] [US1] Create `StorediOS/StorediOS/Views/BalanceHistoryView.swift`: `card-history-section` listing the card's `BalanceEvent`s sorted by `timestamp` descending, each showing signed amount + date.
- [X] T010 [US1] Integrate into `StorediOS/StorediOS/Views/CardDetailView.swift`: add `card-mark-spent-button` (presents `MarkSpentView` as a sheet) and embed `BalanceHistoryView` as `card-history-section`.
- [X] T011 [P] [US1] In `StorediOS/StorediOS/Views/CardView.swift`, render a muted/used treatment plus a `vault-card-used-tag` overlay when `card.isUsedUp`.
- [X] T012 [US1] Add `StorediOS/StorediOSUITests/BalanceManagementUITests.swift` test `testMarkSpentUpdatesBalance`: open card, mark $12.50 spent, assert balance/total/history; "Used it all" → `vault-card-used-tag`; overspend → disabled confirm + `mark-spent-error`.

**Checkpoint**: US1 fully testable on its own; spend math green; widget total refreshes.

---

## Phase 4: User Story 2 — Lock the Vault with Face ID (P2)

**Goal**: Biometric gate on launch and on background-return beyond grace; content hidden while locked or inactive (incl. app-switcher snapshot).

**Independent Test**: Launch `UI_TESTING_LOCKED` → `vault-lock-view` shown, no `vault-card-stack`. (Real biometric flow verified manually on device per quickstart.)

### Implementation

- [X] T013 [US2] Create `StorediOS/StorediOS/Services/VaultLockController.swift` (`ObservableObject`): `@Published var isLocked`, `lastBackgroundedAt`, `authenticate()` using `LAContext().evaluatePolicy(.deviceOwnerAuthentication, ...)`; start unlocked when a `UI_TESTING*` bypass flag is set, locked otherwise; 30s re-lock grace logic.
- [X] T014 [US2] Create `StorediOS/StorediOS/Views/VaultLockView.swift`: `vault-lock-view` container with lock glyph and `vault-unlock-button` that calls `authenticate()` / retry; respects Reduce Motion.
- [X] T015 [US2] Wire lifecycle in `StorediOS/StorediOS/Views/HomeView.swift` (and/or `StorediOSApp.swift`): inject `VaultLockController`; overlay `VaultLockView` while `isLocked`; observe `ScenePhase` to set `lastBackgroundedAt`/re-lock on `.active`; force-locked when `UI_TESTING_LOCKED`.
- [X] T016 [US2] Add a `vault-privacy-cover` opaque overlay shown whenever `scenePhase != .active` so balances/numbers are absent from the app-switcher snapshot.
- [X] T017 [P] [US2] Add `BalanceManagementUITests.testLockScreenShown`: launch `UI_TESTING_LOCKED`, assert `vault-lock-view` exists and `vault-card-stack` does not; capture screenshot.

**Checkpoint**: Locked state renders and hides data; bypass works only under `UI_TESTING*`.

---

## Phase 5: User Story 3 — Search the Vault (P3)

**Goal**: Filter the vault by merchant name as the user types; empty-results state; clearing restores the vault.

**Independent Test**: Launch `UI_TESTING_WITH_CARDS` → type a merchant substring in `vault-search-field` → only matching cards remain; clear → full vault returns.

### Implementation

- [X] T018 [US3] In `StorediOS/StorediOS/Views/HomeView.swift`, add `@State searchText` + `.searchable(text:)` (`vault-search-field`) and a `filteredCards` derivation using case/diacritic-insensitive partial match on `merchant.displayName`; the card stack renders `filteredCards`.
- [X] T019 [US3] Add a `vault-search-empty` state in `HomeView` shown when an active search yields no matches; clearing search restores `@Query` order.
- [X] T020 [P] [US3] Add `BalanceManagementUITests.testSearchFiltersByMerchant`: type a known merchant substring → only matching `vault-card-*`; type nonsense → `vault-search-empty`; clear → full stack.

**Checkpoint**: Search filters live and restores cleanly; no impact on locked state.

---

## Phase 6: User Story 4 — Merchant Detail & "Use First" (P3)

**Goal**: Swipeable carousel of a merchant's cards with combined balance and a "Use first" badge on the soonest-to-expire card.

**Independent Test**: Launch `UI_TESTING_WITH_CARDS` → open a multi-card merchant's card → `card-open-merchant-button` → `merchant-detail-view` with carousel, correct `merchant-combined-balance`, single `merchant-use-first-badge`.

### Implementation

- [X] T021 [US4] Create `StorediOS/StorediOS/Services/MerchantGroupingService.swift`: `static func cards(for:in:) -> [Card]` and `static func useFirst(in:) -> Card?` (earliest non-nil `expirationDate`, `nil` when none).
- [X] T022 [P] [US4] Write `StorediOS/StorediOSTests/MerchantGroupingServiceTests.swift`: grouping returns only that merchant's cards; `useFirst` picks soonest expiry; returns `nil` when no card has an expiry; combined-balance sum correct.
- [X] T023 [US4] Create `StorediOS/StorediOS/Views/MerchantDetailView.swift`: `merchant-detail-view` with `TabView(.page)` of `merchant-card-page-{index}`, `merchant-combined-balance` header (Σ `cachedBalance`), and `merchant-use-first-badge` overlaid on the `useFirst` card.
- [X] T024 [US4] In `StorediOS/StorediOS/Views/CardDetailView.swift`, add `card-open-merchant-button` shown only when the card's merchant has >1 card; presents `MerchantDetailView`.
- [X] T025 [P] [US4] Add `BalanceManagementUITests.testMerchantDetailUseFirst`: open multi-card merchant → assert carousel pages, combined balance, single use-first badge on soonest-to-expire.

**Checkpoint**: Merchant view independently demonstrable; grouping logic unit-green.

---

## Phase 7: Polish & Cross-Cutting

- [X] T026 Accessibility pass on new views (`MarkSpentView`, `VaultLockView`, `MerchantDetailView`, `BalanceHistoryView`): Dynamic Type, Reduce Motion (carousel/animations), High Contrast; verify VoiceOver labels on new controls.
- [X] T027 Verify design tokens are used (no hardcoded canvas/accent/radius) across new views per constitution Development Workflow.
- [X] T028 Regression: run `StorediOSUITests/ScreenshotTests` and `StorediOSUITests/ImportScreenshotTests` plus the new `BalanceManagementUITests`; confirm all green.
- [X] T029 Update the running build write-up (portfolio deliverable) with Stage 5 notes, and mark all tasks `[X]`.

**Checkpoint**: Full suite green; spec Success Criteria SC-001…SC-005 satisfied.

---

## Dependencies & Execution Order

- **Setup (P1) → Foundational (P2)** block everything.
- **User stories** are independently testable after Phase 2:
  - US1 (P1) is the MVP and should land first.
  - US2, US3, US4 each depend only on Setup/Foundational, not on each other — but US2, US3, and US4 all edit `HomeView.swift`/`CardDetailView.swift`, so their tasks touching those files are **sequential** with each other (not `[P]`).
- **Polish (Phase 7)** runs last.

### Story completion order

```text
Setup → Foundational → US1 (MVP) → US2 → US3 → US4 → Polish
```

## Parallel Execution Examples

- Within US1: T007 (BalanceServiceTests) ‖ T009 (BalanceHistoryView) ‖ T011 (CardView used tag) — different files.
- Within US4: T022 (grouping tests) ‖ T021 (service) once the service signature exists; T025 after the view.
- Cross-story service+test pairs (T006/T007, T021/T022) are parallelizable with other stories' service work since they live in separate files.

> Tasks editing the same file are never marked `[P]`: `HomeView.swift` (T015, T016, T018, T019) and
> `CardDetailView.swift` (T010, T024) must be done sequentially.

## Implementation Strategy

1. **MVP first**: Ship US1 (mark amount spent) — the core day-to-day value — and demo it.
2. **Security next**: US2 (Face ID lock) before any release, per constitution Principle II.
3. **Convenience**: US3 (search) and US4 (merchant detail) as incremental polish.
4. **Harden**: Phase 7 accessibility + regression, then mark tasks complete.
