# Quickstart: Balance Management & Polish

Validation guide proving Stage 5 works end-to-end. See [contracts/ui-contracts.md](contracts/ui-contracts.md)
for identifiers and [data-model.md](data-model.md) for the balance/lock state model.

## Prerequisites

- Xcode 26, iOS 26.2 simulator (iPhone 17 Pro).
- Build scheme: `StorediOS`.

## Build & test commands

```sh
# Build
xcodebuild build -scheme StorediOS \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro'

# Unit tests (balance math + merchant grouping)
xcodebuild test -scheme StorediOS \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro' \
  -only-testing:StorediOSTests/BalanceServiceTests \
  -only-testing:StorediOSTests/MerchantGroupingServiceTests

# UI / screenshot tests
xcodebuild test -scheme StorediOS \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro' \
  -only-testing:StorediOSUITests/BalanceManagementUITests
```

## Scenario 1 — Mark amount spent (US1, P1)

1. Launch with `UI_TESTING_WITH_CARDS`; tap the card stack to open a card with a known balance.
2. Tap **Mark Amount Spent** (`card-mark-spent-button`), enter `12.50`, confirm.
3. **Expect**: card balance drops by $12.50, the home hero total drops by the same, and a `-$12.50`
   entry appears in `card-history-section`.
4. Reopen, tap **Used it all** → confirm. **Expect**: balance $0.00 and the used treatment
   (`vault-card-used-tag`).
5. Enter an amount greater than the balance → **Expect**: confirm disabled and `mark-spent-error`.

## Scenario 2 — Face ID vault lock (US2, P2)

1. Launch with `UI_TESTING_LOCKED`. **Expect**: `vault-lock-view` is shown and no card data is
   visible.
2. On a real device (manual): launch normally → biometric prompt → authenticate → vault appears.
   Background the app > 30s, return → prompted again. Background < 30s, return → no prompt.
3. Open the multitasking switcher while in the app → **Expect**: the snapshot shows the privacy
   cover, not balances.

## Scenario 3 — Search (US3, P3)

1. Launch with `UI_TESTING_WITH_CARDS`. Type a merchant substring into `vault-search-field`.
2. **Expect**: only matching cards remain in `vault-card-stack`.
3. Type text matching nothing → **Expect**: `vault-search-empty`. Clear the field → full vault
   returns.

## Scenario 4 — Merchant detail & "Use first" (US4, P3)

1. Launch with `UI_TESTING_WITH_CARDS` (seed includes a merchant with multiple cards, differing
   expirations). Open such a card, tap **View all from this merchant** (`card-open-merchant-button`).
2. **Expect**: `merchant-detail-view` with a swipeable carousel (`merchant-card-page-*`),
   `merchant-combined-balance` equal to the sum, and a single `merchant-use-first-badge` on the
   soonest-to-expire card.

## Definition of done

- All four scenarios pass; unit tests green (balance math, overspend rejection, grouping/"use first").
- No card number, balance, or barcode is visible while locked or in the app-switcher snapshot.
- `NSFaceIDUsageDescription` present in Info.plist; lock bypass only under `UI_TESTING*`.
- Regression: existing `ScreenshotTests` and `ImportScreenshotTests` still pass.
