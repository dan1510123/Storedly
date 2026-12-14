# Feature Specification: Card Vault + Home Screen

**Feature Branch**: `001-card-vault-home`

**Created**: 2026-06-14

**Status**: Draft

**Input**: User description: "Stage 1 — Card Vault + Home Screen. SwiftData models (Card, Merchant, Barcode, ImageAsset, Reminder, BalanceEvent) with CryptoKit encryption for card numbers/PINs. Vertical overlapping card stack (~68pt peek), hero total with count-up animation (Reduced Motion aware), merchant color dataset (~100 US merchants) + deterministic HSL fallback + contrast-aware text, empty state copy ("average household has $187 in unused gift cards")."

## User Scenarios & Testing *(mandatory)*

### User Story 1 - View Gift Card Vault (Priority: P1)

A user opens Storedly for the first time and sees their card vault. If they have cards, a vertical overlapping stack is displayed with the total balance shown in a hero count-up animation at the top. If they have no cards, they see a welcoming empty state.

**Why this priority**: This is the landing experience — every user sees it on every launch. It must work before any other feature has value.

**Independent Test**: Launch the app with zero cards → empty state visible. Add one or more cards manually (or via seed data) → stack renders, hero total animates on launch.

**Acceptance Scenarios**:

1. **Given** the app is launched with no cards, **When** the home screen loads, **Then** an empty state is displayed with the copy "average household has $187 in unused gift cards."
2. **Given** cards exist, **When** the home screen loads, **Then** a vertical overlapping card stack is shown with each card peeking ~68pt below the one above it.
3. **Given** cards exist, **When** the home screen loads, **Then** a hero total displays the sum of all card balances and animates upward from zero (count-up), playing once per launch.
4. **Given** the user has enabled Reduce Motion in system settings, **When** the home screen loads, **Then** the hero total appears instantly without animation.

---

### User Story 2 - Card Visual Identity (Priority: P2)

Each card in the stack renders with the correct merchant color — pulled from the bundled dataset for known merchants, or derived from a deterministic HSL algorithm for unknown merchants. Text on each card is legible regardless of card background lightness.

**Why this priority**: The visual design is the app's differentiator. Without correct merchant colors and readable text, the core "feel" is broken.

**Independent Test**: Add a card for a known merchant (e.g., Starbucks) and one with an unknown merchant name → both render with distinct, appropriate background colors and legible text.

**Acceptance Scenarios**:

1. **Given** a card belongs to a merchant in the bundled dataset, **When** the card is displayed, **Then** the card background uses that merchant's brand color.
2. **Given** a card belongs to an unknown merchant, **When** the card is displayed, **Then** the card background uses a color deterministically derived from the merchant name (same name always yields same color).
3. **Given** a card with a light background color, **When** the card is displayed, **Then** text on the card renders in dark tones to maintain readability.
4. **Given** a card with a dark background color, **When** the card is displayed, **Then** text on the card renders in light tones.

---

### User Story 3 - Secure Card Data Storage (Priority: P3)

Card numbers and PINs are encrypted before being written to persistent storage. Users never see raw sensitive data exposed in logs, backups, or storage inspection.

**Why this priority**: Data security is a constitution-level requirement. However, it is not user-visible and can be validated independently of the UI.

**Independent Test**: Add a card with a card number and PIN → inspect on-device persisted records → confirm stored values are ciphertext, not plaintext.

**Acceptance Scenarios**:

1. **Given** a user saves a card with a card number, **When** the data is written to storage, **Then** the card number is stored as ciphertext, not plaintext.
2. **Given** a user saves a card with a PIN, **When** the data is written to storage, **Then** the PIN is stored as ciphertext, not plaintext.
3. **Given** encrypted card data exists, **When** the app reads a card for display, **Then** the decrypted card number and PIN are surfaced correctly in the UI.
4. **Given** a user inspects on-device storage, **When** they examine any card record, **Then** card number and PIN values are unreadable ciphertext, not plaintext.

---

### Edge Cases

- What happens when a merchant name is an empty string or whitespace? (HSL fallback must still produce a valid color.)
- What happens when total balance is zero but cards exist? (Hero total should show $0.00, not trigger empty state.)
- What if all cards have expired? (Stack still renders; empty state is for zero cards only.)
- What if a card has no card number or PIN? (Encryption step is skipped; card saves normally.)
- What if two merchants produce the same HSL fallback color? (Acceptable — determinism is the goal, not uniqueness.)

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: The app MUST display an empty state with the copy "average household has $187 in unused gift cards" when no cards exist in the vault.
- **FR-002**: The app MUST display a vertical overlapping card stack with each card peeking approximately 68pt below the one above it when one or more cards exist.
- **FR-003**: The app MUST display a hero total representing the sum of all card balances at the top of the home screen.
- **FR-004**: The hero total MUST animate from zero to the current total (count-up) once per app launch, unless the user has enabled Reduce Motion in system settings.
- **FR-005**: Each card MUST display: merchant wordmark (top-left), balance (top-right), last 4 digits of card number (bottom-left), expiration date (bottom-right).
- **FR-006**: The app MUST use the bundled merchant color dataset (≥100 US merchants) to assign background colors to known merchant cards.
- **FR-007**: The app MUST use a deterministic HSL algorithm to derive a background color for cards whose merchant is not in the dataset; the same merchant name MUST always produce the same color.
- **FR-008**: The app MUST apply contrast-aware text rendering: dark text on light card backgrounds, light text on dark card backgrounds.
- **FR-009**: Card numbers MUST be encrypted before being written to any persistent store or sync backend.
- **FR-010**: PINs MUST be encrypted before being written to any persistent store or sync backend.
- **FR-011**: The data model MUST include the following entities: Card, Merchant, Barcode, ImageAsset, Reminder, BalanceEvent.
- **FR-012**: Card balance MUST be derived from BalanceEvent deltas; no entity MUST store balance as a mutable field that is the source of truth.
- **FR-013**: Merchant grouping MUST be resolved at the presentation layer, not encoded as a SwiftData relationship.

### Key Entities *(include if feature involves data)*

- **Card**: Represents a single gift card. Holds encrypted card number, encrypted PIN, expiration date, and a reference to its Merchant and associated Barcodes/ImageAssets.
- **Merchant**: Represents a merchant brand. Holds name and brand color (if in dataset).
- **Barcode**: Represents a scannable code associated with a card. Holds symbology type and encoded value.
- **ImageAsset**: Represents a photo of a physical card attached to a Card record.
- **Reminder**: Represents a scheduled expiration reminder linked to a Card.
- **BalanceEvent**: Represents a single balance delta event (e.g., initial load, spend). The current balance is the sum of all deltas for a given card.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: A user with 10 cards sees the complete card stack render within 1 second of app launch.
- **SC-002**: The hero total count-up animation completes within 1.5 seconds on supported devices.
- **SC-003**: 100% of known merchant cards (from the bundled dataset) display the correct brand color without manual intervention.
- **SC-004**: Text on every card passes WCAG AA contrast ratio (4.5:1) against its card background color.
- **SC-005**: No card number or PIN value is readable as plaintext in any on-device storage file or synced cloud record.
- **SC-006**: The app launches to a fully rendered home screen (cards or empty state) in under 2 seconds on a supported device.

## Assumptions

- The user is the sole account holder; no multi-user or family vault scenario is in scope (per constitution V1 boundary).
- StoreKit entitlement enforcement (5-card free limit) is deferred to a later implementation pass; this spec covers unlimited card display.
- The merchant color dataset will be bundled as a static file (e.g., JSON or Swift enum); runtime network fetching is out of scope.
- Card number display in the UI shows only the last 4 digits; full decryption is not required for home screen display.
- CloudKit sync is the backend but sync conflict resolution is not explicitly in scope for this stage — basic CloudKit container setup is sufficient.
- Balance figures use the device locale's currency formatting.
