# Quickstart Validation Guide: Card Vault + Home Screen

**Feature**: 001-card-vault-home
**Date**: 2026-06-14

This guide describes how to validate the feature works end-to-end after implementation.

---

## Prerequisites

- Xcode 15+ with iOS 17 Simulator
- Project opens and builds without errors (`StorediOS.xcodeproj`)
- No existing simulator data from prior runs (or reset simulator)

---

## Scenario 1: Empty Vault State

**Goal**: Confirm the empty state renders correctly on first launch.

1. Reset simulator content and settings (Simulator → Device → Erase All Content and Settings)
2. Run the app on iPhone 15 Pro simulator
3. **Expected**: Empty state view is visible with the text "average household has $187 in unused gift cards"
4. **Expected**: No card stack is shown
5. **Expected**: An "Add Card" button is visible

**UI Test**: `StorediOSUITests.testEmptyVaultState`
**Accessibility check**: `vault-empty-state` identifier present; `vault-card-stack` absent

---

## Scenario 2: Card Stack Renders

**Goal**: Confirm the card stack shows with correct overlapping layout.

1. Seed the vault with 3+ cards (via UI test helpers or manual entry once Add Card is available)
2. Launch the app
3. **Expected**: Card stack visible at `vault-card-stack`
4. **Expected**: Cards overlap with approximately 68pt peek between them
5. **Expected**: Each card shows merchant name (top-left), balance (top-right), last 4 (bottom-left), expiry (bottom-right)
6. **Expected**: Empty state (`vault-empty-state`) is NOT visible

**UI Test**: `StorediOSUITests.testCardStackRendersWithMultipleCards`

---

## Scenario 3: Hero Total Animation

**Goal**: Confirm count-up animation plays on launch.

1. Seed vault with cards totalling a known amount (e.g., $75.00)
2. Launch the app
3. **Expected**: Hero total (`vault-hero-total`) starts at $0.00 and animates to $75.00 within ~1.5 seconds
4. Kill and relaunch the app
5. **Expected**: Animation plays again from $0.00

**UI Test**: `StorediOSUITests.testHeroTotalDisplaysCorrectValue` (validates final value after animation completes)

---

## Scenario 4: Reduce Motion

**Goal**: Confirm animation is suppressed when Reduce Motion is enabled.

1. Enable Reduce Motion: Simulator → Settings → Accessibility → Motion → Reduce Motion ON
2. Seed vault with cards
3. Launch the app
4. **Expected**: Hero total appears at its final value immediately, no animation
5. **Expected**: Value is still correct

**UI Test**: Cannot automate accessibility setting from XCUITest directly — validate manually or via snapshot test with Reduce Motion env override.

---

## Scenario 5: Merchant Colors

**Goal**: Confirm brand colors and contrast-aware text.

1. Add a card for "Starbucks" (known merchant)
2. Add a card for "Xyzzy Coffee" (unknown merchant)
3. **Expected**: Starbucks card uses `#00704A` (dark green) background with light text
4. **Expected**: Xyzzy Coffee card uses a deterministic HSL-derived color
5. Add a second "Xyzzy Coffee" card; **Expected**: identical background color to the first

**Unit Test**: `StorediOSTests.testMerchantColorServiceKnownMerchant`, `testMerchantColorServiceDeterministicFallback`

---

## Scenario 6: Encryption Validation

**Goal**: Confirm card numbers and PINs are not stored as plaintext.

1. Add a card with card number `4111111111111111` and PIN `1234`
2. Using Xcode's data browser or a debug build that exports the SwiftData store, inspect the raw record
3. **Expected**: No occurrence of `4111111111111111` or `1234` as plaintext in any stored field

**Unit Test**: `StorediOSTests.testEncryptionServiceRoundTrip`, `testCardNumberNotStoredAsPlaintext`

---

## Running the UI Test Suite

```bash
xcodebuild test \
  -project StorediOS/StorediOS.xcodeproj \
  -scheme StorediOS \
  -destination 'platform=iOS Simulator,name=iPhone 15 Pro' \
  -testPlan StorediOSUITests
```

Key test classes:
- `StorediOSUITests` — end-to-end UI scenarios (uses accessibility identifiers from [ui-contracts.md](contracts/ui-contracts.md))
- `StorediOSTests` — unit tests for `EncryptionService`, `MerchantColorService`, balance derivation

---

## Screenshot Validation Points

These are good moments to capture screenshots for regression comparison:

| Moment | What to capture |
|--------|----------------|
| Empty vault | Full home screen |
| 1 card | Stack with single card, hero total |
| 3 cards | Overlapping stack, all three card faces |
| Known merchant (Starbucks) | Card background color |
| Light-background card | Verify dark text contrast |
| Dark-background card | Verify light text contrast |
