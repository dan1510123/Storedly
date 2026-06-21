# UI Contracts: Balance Management & Polish

This app's "interface" is its SwiftUI surface. These contracts define the accessibility identifiers,
states, and behaviors each screen MUST expose so XCUITest can drive and verify them — the same
convention used in Stages 1–4.

## Launch arguments

| Argument | Effect |
|---|---|
| `UI_TESTING` | Empty in-memory store; **vault lock bypassed** (starts unlocked) |
| `UI_TESTING_WITH_CARDS` | Seeded store with non-zero balances + a multi-card merchant; lock bypassed |
| `UI_TESTING_LOCKED` | Renders `VaultLockView` (locked state) for screenshotting; no real biometric call |

All `UI_TESTING*` arguments disable the biometric gate. The bypass MUST be unreachable in shipping
builds (compiled-in launch-arg check only).

## Vault lock — `VaultLockView`

| Identifier | Type | Notes |
|---|---|---|
| `vault-lock-view` | container | Present while `isLocked`; hides all card data |
| `vault-unlock-button` | button | Triggers `authenticate()` / retry |

- **Given** `UI_TESTING_LOCKED`, **Then** `vault-lock-view` exists and no `vault-card-stack` is shown.
- While `scenePhase != .active`, a `vault-privacy-cover` overlay MUST be present over the vault.

## Home (search) — `HomeView`

| Identifier | Type | Notes |
|---|---|---|
| `vault-search-field` | searchField | From `.searchable`; filters by merchant name |
| `vault-search-empty` | static text | Shown when an active search matches no cards |
| `vault-card-stack` | container | Existing; reflects the filtered set during search |

- **Given** cards from multiple merchants, **When** `vault-search-field` gets a merchant substring,
  **Then** only matching `vault-card-*` remain.
- **When** the field is cleared, **Then** the full stack returns.

## Card detail — `CardDetailView`

| Identifier | Type | Notes |
|---|---|---|
| `card-mark-spent-button` | button | Opens `MarkSpentView` |
| `card-history-section` | container | Reverse-chronological `BalanceEvent` list |
| `card-open-merchant-button` | button | Present only when the merchant has >1 card; opens `MerchantDetailView` |

## Mark spent — `MarkSpentView`

| Identifier | Type | Notes |
|---|---|---|
| `mark-spent-view` | container | The sheet |
| `mark-spent-amount-field` | textField | Decimal entry |
| `mark-spent-used-all-button` | button | Prefills full remaining balance |
| `mark-spent-confirm-button` | button | **Disabled** unless `0 < amount <= balance` |
| `mark-spent-error` | static text | Shown on an over-balance attempt |

- **Given** a $45.00 card, **When** `12.50` is confirmed, **Then** the card balance reads $32.50 and
  a `-$12.50` row appears in `card-history-section`.
- **Given** a $20.00 card, **When** `mark-spent-used-all-button` is confirmed, **Then** balance reads
  $0.00 and the card shows the used treatment (`vault-card-used-tag` visible on its `CardView`).
- **Given** a $10.00 card, **When** `15.00` is entered, **Then** `mark-spent-confirm-button` is
  disabled and `mark-spent-error` is shown.

## Merchant detail — `MerchantDetailView`

| Identifier | Type | Notes |
|---|---|---|
| `merchant-detail-view` | container | Paged carousel root |
| `merchant-combined-balance` | static text | Sum of the merchant's card balances |
| `merchant-card-page-{index}` | container | One per card in the carousel |
| `merchant-use-first-badge` | view | On the soonest-to-expire card; absent when no card has an expiry |

- **Given** a merchant with 3 cards, **Then** `merchant-combined-balance` equals their sum and three
  `merchant-card-page-*` exist.
- **Given** differing expirations, **Then** exactly one `merchant-use-first-badge` is present on the
  soonest-to-expire page.

## Card visual — `CardView` (extension)

| Identifier | Type | Notes |
|---|---|---|
| `vault-card-used-tag` | view | Present when `card.isUsedUp`; the card renders muted |
