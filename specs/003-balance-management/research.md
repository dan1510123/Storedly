# Research: Balance Management & Polish

Phase 0 decisions resolving the open questions from the spec's Assumptions and the plan's
Technical Context. No `NEEDS CLARIFICATION` markers remain.

## 1. Biometric authentication policy

- **Decision**: Use `LAContext().evaluatePolicy(.deviceOwnerAuthentication, ...)`.
- **Rationale**: `.deviceOwnerAuthentication` gives Face ID / Touch ID **with the device passcode as
  the system fallback** when biometrics fail or aren't enrolled — satisfying FR-010 with one call.
  `.deviceOwnerAuthenticationWithBiometrics` would have no passcode fallback.
- **Alternatives considered**: Biometrics-only (rejected: no fallback, locks out users without
  enrolled biometrics); a custom in-app PIN (rejected: out of scope, reinvents the system passcode,
  adds a secret to store).

## 2. Re-lock timing / grace period

- **Decision**: Lock on cold launch. On `scenePhase == .background`, stamp the time. On `.active`,
  re-lock if more than **30 seconds** have elapsed since backgrounding; otherwise stay unlocked.
  Independently, show an opaque privacy cover whenever `scenePhase != .active`.
- **Rationale**: Balances the constitution's privacy mandate with the spec's "don't nag on rapid app
  switching." 30s tolerates a quick hop to Messages to read a code, but a real context switch
  (pocketing the phone) re-locks. The privacy cover is separate from re-lock so the app-switcher
  snapshot is always safe (FR-011) even within the grace window.
- **Alternatives considered**: Immediate re-lock on every background (rejected: nags during the
  common "switch out to copy a code" flow); no re-lock until next cold launch (rejected: weak
  privacy if the phone is handed over while the app is resident).

## 3. App-switcher snapshot privacy

- **Decision**: A full-bleed opaque cover view (app icon / lock glyph on the canvas color) rendered
  via an overlay bound to `scenePhase != .active`.
- **Rationale**: iOS captures the snapshot as the app resigns active; covering content at that moment
  keeps balances and numbers out of the multitasking switcher. Pure SwiftUI, no UIKit needed.
- **Alternatives considered**: `UIApplication` blur via a UIKit window (rejected: heavier, not needed
  when a SwiftUI overlay driven by `scenePhase` suffices).

## 4. Zero-balance ("used up") card behavior

- **Decision**: A card at `cachedBalance <= 0` stays in the vault and is shown with a muted/"Used"
  treatment (e.g., reduced opacity + a "Used" tag). `Card.isUsedUp` is a **derived** property, not a
  stored field. Deletion stays a manual user action.
- **Rationale**: Honors event-sourcing (III) — reaching zero is just the running sum hitting 0, not a
  state flag. Keeping the card preserves history and lets the user confirm it's spent before deleting.
- **Alternatives considered**: Auto-delete at zero (rejected: destroys history, surprises users);
  a stored `status` enum (rejected: adds state that can drift from the event log).

## 5. Spend entry & validation

- **Decision**: A sheet with a decimal amount field plus a "Used it all" shortcut. Confirm is
  disabled unless `0 < amount <= cachedBalance`; an inline message explains an over-balance entry.
- **Rationale**: Meets SC-001 (≤3 taps, <10s) and FR-004 (overspend blocked with explanation).
  "Used it all" prefills the full remaining balance for the most common case.
- **Alternatives considered**: A free "set new balance" field (rejected: that's an edit, not an
  event, and violates the event-sourced model); quick-pick chips like -$5/-$10 (deferred: nice-to-have,
  not required by the spec).

## 6. Search matching

- **Decision**: Filter on `Merchant.displayName` using case- and diacritic-insensitive partial match
  (`localizedStandardContains` / folded comparison). Drive it with SwiftUI `.searchable`.
- **Rationale**: FR-013/FR-014 — as-you-type, partial, accent-insensitive. `.searchable` is the
  native idiom and gives the system search bar, clear button, and dismissal for free.
- **Alternatives considered**: A custom `TextField` filter bar (rejected: reimplements `.searchable`);
  matching last-four/notes too (rejected: explicitly out of scope this stage).

## 7. Merchant carousel & "Use first"

- **Decision**: `TabView` with `.tabViewStyle(.page)` over the merchant's cards; combined balance =
  sum of `cachedBalance`; "Use first" badge on the card with the earliest non-nil `expirationDate`.
  Reached from `CardDetailView` when the card's merchant has >1 card.
- **Rationale**: FR-016–FR-018. Paged `TabView` is the native swipeable carousel. Soonest-expiry is a
  pure function over the group, unit-testable without UI.
- **Alternatives considered**: A horizontal `ScrollView` with paging (rejected: `TabView(.page)` gives
  page indicators and snapping for free); flagging by lowest balance (rejected: spec defines "use
  first" by expiry urgency).

## 8. Widget consistency after a spend

- **Decision**: Call the existing `WidgetDataWriter.update(total:count:)` after every successful
  spend so the total-value widget reflects the new total.
- **Rationale**: Stage 4 already publishes the total to the App Group; spending changes the total, so
  refresh on write. No new mechanism.
- **Alternatives considered**: Rely on `HomeView.onChange(of: actualTotal)` only (kept as a backstop,
  but writing on spend guarantees freshness even if home isn't re-rendered).

## 9. Testing biometrics in the simulator

- **Decision**: Bypass the lock under any `UI_TESTING*` launch arg; add `UI_TESTING_LOCKED` to force
  the `VaultLockView` for a screenshot. Unit-test balance/search/grouping logic directly; do not
  attempt to script the system biometric sheet.
- **Rationale**: The simulator can simulate enrolled biometrics via menu but not reliably under
  automation; the constitution already permits a test-only bypass. Logic lives in services that are
  testable without the UI.
- **Alternatives considered**: Driving `Features ▸ Face ID ▸ Matching Face` via the Simulator menu in
  XCUITest (rejected: flaky, not scriptable through XCUITest).
