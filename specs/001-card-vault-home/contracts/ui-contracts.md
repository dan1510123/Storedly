# UI Contracts: Card Vault + Home Screen

**Feature**: 001-card-vault-home
**Date**: 2026-06-14

These contracts define the observable behavior of each screen and component — what a user (or UI test) can see and interact with. They are implementation-agnostic.

---

## HomeView

**Trigger**: App launch / root navigation

### State: Empty Vault

| Observable | Expected Value |
|-----------|----------------|
| Empty state visible | YES |
| Empty state copy | "average household has $187 in unused gift cards" |
| Card stack visible | NO |
| Hero total visible | NO (or shows $0.00 per design decision) |
| Add card button | Visible and tappable |

### State: Vault Has Cards

| Observable | Expected Value |
|-----------|----------------|
| Card stack visible | YES |
| Hero total visible | YES |
| Hero total value | Sum of all card `cachedBalance` values, formatted as currency |
| Hero total animation | Plays once from $0 to total on first appearance |
| Hero total animation (Reduce Motion ON) | No animation; shows final value immediately |
| Empty state visible | NO |
| Number of visible card tops | min(cardCount, visibleStackDepth) |
| Card peek height | ~68pt between card tops |

---

## CardView

**Trigger**: Rendered as part of the card stack

| Observable | Expected Value |
|-----------|----------------|
| Merchant wordmark / name | Top-left of card |
| Balance | Top-right, formatted as currency |
| Last 4 digits | Bottom-left; "••••" if card number not set |
| Expiration date | Bottom-right; "No expiry" if not set |
| Background color | Merchant brand color (dataset) OR deterministic HSL color |
| Text color | Dark on light backgrounds; light on dark backgrounds |
| Contrast ratio | ≥ 4.5:1 (WCAG AA) against background |
| Card corner radius | 18pt |

---

## MerchantColorService Contract

| Input | Expected Output |
|-------|----------------|
| Known merchant name (e.g., "starbucks") | Exact brand hex color from dataset |
| Unknown merchant name | Deterministic HSL color; same name → same color across launches |
| Empty string | Valid fallback color (no crash) |
| Same name, two calls | Identical color both times |

---

## EncryptionService Contract

| Operation | Input | Expected Output |
|-----------|-------|----------------|
| Encrypt | Plaintext string | Non-empty `Data`; not equal to UTF-8 encoding of input |
| Decrypt | Previously encrypted `Data` | Original plaintext string |
| Decrypt | Tampered `Data` | Throws error; does not return garbage plaintext |
| Encrypt then decrypt | Any string | Round-trip produces identical string |

---

## XCUITest Accessibility Identifiers

These identifiers MUST be set on UI elements to enable automated testing:

| Element | Accessibility Identifier |
|---------|--------------------------|
| Empty state view | `vault-empty-state` |
| Empty state label | `vault-empty-state-label` |
| Hero total label | `vault-hero-total` |
| Card stack container | `vault-card-stack` |
| Individual card (by index) | `vault-card-{index}` |
| Card merchant label | `card-merchant-{id}` |
| Card balance label | `card-balance-{id}` |
| Card last4 label | `card-last4-{id}` |
| Card expiry label | `card-expiry-{id}` |
| Add card button | `vault-add-card-button` |
