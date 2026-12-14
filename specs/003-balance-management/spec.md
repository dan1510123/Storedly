# Feature Specification: Balance Management & Polish

**Feature Branch**: `003-balance-management`

**Created**: 2026-06-20

**Status**: Draft

**Input**: User description: "stage 5"

## User Scenarios & Testing *(mandatory)*

This stage turns Storedly from a passive vault into a tool people use at the register: it lets
users record what they spend so balances stay accurate, protects that financial data behind a
biometric lock, makes a growing vault searchable, and groups multiple cards from the same
merchant into one place with guidance on which to use first.

### User Story 1 - Mark an amount spent (Priority: P1)

After paying with a gift card, the user records what they just spent so the card's remaining
balance reflects reality. From the card's detail screen they tap "Mark Amount Spent," enter the
amount (or choose "Used it all"), and confirm. The card balance and the home-screen total update
immediately, and the deduction is added to the card's history.

**Why this priority**: An inaccurate balance makes the whole vault untrustworthy. Recording
spending is the single most frequent ongoing action and the core of "balance management." Without
it, every other number in the app drifts from reality.

**Independent Test**: Open a card with a known balance, mark an amount spent, and confirm the
card balance, the hero total, and the card's history all reflect the deduction — with no other
stage-5 feature present.

**Acceptance Scenarios**:

1. **Given** a card with a $45.00 balance, **When** the user marks $12.50 spent and confirms,
   **Then** the card shows $32.50, the home total drops by $12.50, and a -$12.50 entry appears in
   the card's history.
2. **Given** a card with a $20.00 balance, **When** the user chooses "Used it all,"
   **Then** the card shows $0.00 and remains in the vault marked as used.
3. **Given** the user is entering a spend amount, **When** the amount exceeds the current balance,
   **Then** confirmation is blocked with a clear message and no deduction is recorded.
4. **Given** a recorded deduction, **When** the user views the card history, **Then** each entry
   shows its amount and date in reverse-chronological order.

---

### User Story 2 - Lock the vault with Face ID (Priority: P2)

When the user opens the app (or returns to it after leaving), the vault contents are hidden behind
a biometric prompt. Card numbers, balances, and barcodes are not visible until the user passes
Face ID (or the device passcode as fallback). This keeps financial data private if the phone is
handed to someone else or left unlocked.

**Why this priority**: The vault holds card numbers and balances; the project constitution makes
biometric protection of vault access non-negotiable. It is P2 only because balance accuracy (P1)
is the headline value of this stage — but it must ship before release.

**Independent Test**: Launch the app, confirm a lock screen blocks the vault, authenticate, and
confirm the vault appears; background and reopen the app to confirm it re-locks.

**Acceptance Scenarios**:

1. **Given** the app is launched fresh, **When** the home screen would appear, **Then** a lock
   screen is shown and no card data is visible until the user authenticates.
2. **Given** the vault is unlocked, **When** the user sends the app to the background and returns,
   **Then** the vault is locked again and requires re-authentication.
3. **Given** biometric authentication fails or is unavailable, **When** the user attempts entry,
   **Then** they are offered the device passcode as a fallback.
4. **Given** the user cancels authentication, **When** the prompt is dismissed, **Then** the vault
   remains locked and offers a way to retry.

---

### User Story 3 - Search the vault (Priority: P3)

As the vault grows, the user searches by merchant name to jump straight to the card they need
instead of scrolling the stack. Typing filters the visible cards in real time; clearing the search
restores the full vault.

**Why this priority**: Valuable once a user has many cards, but the vault is usable without it for
small collections. It is a convenience layer on top of the existing home screen.

**Independent Test**: With several cards present, type part of a merchant name and confirm only
matching cards remain; clear the field and confirm all cards return.

**Acceptance Scenarios**:

1. **Given** a vault with multiple merchants, **When** the user types part of a merchant name,
   **Then** only cards whose merchant matches are shown.
2. **Given** an active search with no matches, **When** no card matches the text, **Then** a clear
   "no results" message is shown.
3. **Given** an active search, **When** the user clears the field, **Then** the full vault is
   restored in its original order.

---

### User Story 4 - Merchant detail with "use first" guidance (Priority: P3)

When a user has more than one card from the same merchant, they open a merchant view that shows all
of that merchant's cards in a horizontal, swipeable carousel along with the combined balance. The
card expiring soonest is flagged with a "Use first" badge so the user spends down the most
time-sensitive card before it lapses.

**Why this priority**: Helps users with several cards from one brand (e.g., multiple Starbucks
cards) avoid letting one expire. It depends on having multiple cards per merchant, so it benefits a
narrower set of users than P1–P3.

**Independent Test**: With two or more cards from one merchant, open the merchant view, swipe
through the carousel, confirm the combined balance is correct, and confirm the soonest-expiring
card carries the "Use first" badge.

**Acceptance Scenarios**:

1. **Given** a merchant with three cards, **When** the user opens the merchant view, **Then** all
   three cards appear in a swipeable carousel and the combined balance equals their sum.
2. **Given** a merchant whose cards have different expiration dates, **When** the merchant view is
   shown, **Then** the soonest-to-expire card carries a "Use first" badge.
3. **Given** a merchant whose cards have no expiration dates, **When** the merchant view is shown,
   **Then** no "Use first" badge is shown and the carousel still functions.

---

### Edge Cases

- Marking an amount spent equal to the exact remaining balance brings the card to $0.00 and marks
  it used (same as "Used it all").
- A spend amount of $0 or a non-numeric/empty entry cannot be confirmed.
- Authentication is requested again after the app has been backgrounded beyond a brief grace
  period; rapidly switching apps should not nag on every return within the grace window.
- Search matching is case- and diacritic-insensitive and matches partial merchant names.
- A merchant with only one card may still be opened in the merchant view; the carousel shows the
  single card and no "Use first" badge.
- When the vault is locked, the total-value widget and any app-switcher snapshot must not reveal
  card balances or numbers.

## Requirements *(mandatory)*

### Functional Requirements

**Balance management (US1)**
- **FR-001**: Users MUST be able to record a spend against a specific card from that card's detail
  view, entering a custom amount or selecting "Used it all."
- **FR-002**: System MUST record each spend as a dated deduction in the card's balance history and
  MUST NOT overwrite or discard prior history.
- **FR-003**: System MUST derive the card's displayed balance and the home-screen total from the
  full history of balance changes, never from a directly edited balance figure.
- **FR-004**: System MUST prevent recording a spend greater than the current balance and MUST
  explain why when it does.
- **FR-005**: System MUST update the card balance, the home total, and the card history immediately
  after a spend is confirmed.
- **FR-006**: A card whose balance reaches $0.00 MUST remain in the vault and be visibly
  distinguished as used.
- **FR-007**: Users MUST be able to view a card's balance history in reverse-chronological order.

**Vault lock (US2)**
- **FR-008**: System MUST require biometric authentication before revealing any card data after a
  fresh launch.
- **FR-009**: System MUST re-lock the vault when the app returns from the background beyond a short
  grace period, requiring re-authentication.
- **FR-010**: System MUST offer the device passcode as a fallback when biometrics fail or are
  unavailable.
- **FR-011**: While locked, system MUST NOT display card numbers, balances, or barcodes, including
  in the app-switcher snapshot.
- **FR-012**: System MUST provide a retry path if authentication is cancelled or fails.

**Search (US3)**
- **FR-013**: Users MUST be able to filter the vault by merchant name with results updating as they
  type.
- **FR-014**: Search matching MUST be case- and diacritic-insensitive and MUST match partial names.
- **FR-015**: System MUST show a clear empty-results state when no card matches, and MUST restore
  the full vault when the search is cleared.

**Merchant detail (US4)**
- **FR-016**: Users MUST be able to open a merchant view showing all cards for that merchant in a
  swipeable horizontal carousel.
- **FR-017**: Merchant view MUST display the combined balance of the merchant's cards.
- **FR-018**: Merchant view MUST flag the soonest-to-expire card with a "Use first" indicator, and
  MUST show no indicator when none of the cards have an expiration date.

### Key Entities *(include if feature involves data)*

- **BalanceEvent** (existing): A single dated change to a card's balance. Spending records a
  negative-delta event. The card's current balance is the running sum of its events.
- **Card** (existing): Holds the cached balance derivation and expiration date used for the "Use
  first" guidance and the used/zero-balance state.
- **Merchant** (existing): Groups cards for the merchant view and combined-balance calculation;
  grouping remains a presentation-layer query, not a stored relationship.
- **Vault lock state** (new, non-entity preference): Whether the vault is currently locked. This is
  transient session/app state, not a persisted top-level data entity.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: A user can record a spend and see the updated balance reflected on the card and the
  home total in under 10 seconds and no more than three taps from the card detail screen.
- **SC-002**: After recording a spend, the displayed card balance and home total exactly equal the
  sum of all recorded balance changes for the affected cards (no drift), in 100% of cases.
- **SC-003**: No card number, balance, or barcode is visible before successful authentication on a
  fresh launch or after returning from the background, in 100% of attempts.
- **SC-004**: With 20+ cards, a user can locate a specific card by merchant name in under 5 seconds
  using search.
- **SC-005**: In a merchant view with multiple cards, the "Use first" badge marks the
  soonest-to-expire card correctly in 100% of cases where at least one card has an expiration date.

## Assumptions

- **Spend-only adjustments**: Stage 5 supports decreasing balances (recording spending). Adding or
  topping up balance is not part of this stage; balances were set at import.
- **Zero-balance cards are kept**: When a card reaches $0.00 it stays in the vault marked as used;
  automatic deletion or archiving is out of scope. Deleting a card remains a manual action.
- **Lock timing**: The vault locks on fresh launch and on returning from the background after a
  short grace period (assumed a few seconds) to avoid nagging during rapid app switching. Biometric
  type follows the device (Face ID or Touch ID), with device passcode as the system-provided
  fallback.
- **Search scope**: Search matches on merchant name only. Searching by balance, last four digits,
  or notes is out of scope for this stage.
- **Merchant grouping**: The merchant view is reached from a card or merchant entry point and groups
  by the card's merchant; it does not introduce a new persisted relationship.
- **Currency**: Amounts use the device locale currency, consistent with the rest of the app.
- **Reduced Motion / Dynamic Type / High Contrast**: All new screens respect system accessibility
  settings, per the project's UX principles.

## Out of Scope

- Adding or topping up balances, transfers between cards, or merging balances across cards.
- A full transaction-ledger UI beyond a simple per-card history list.
- Automated balance checking against merchant systems.
- Editing or deleting individual past balance-history entries.
- Per-card or app-level lock customization beyond the biometric vault lock (e.g., custom timeout
  settings UI).
