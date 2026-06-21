# Data Model: Balance Management & Polish

**No schema migration.** This feature reuses the existing SwiftData entities. The only persisted
change is *new rows* in the `BalanceEvent` log. Everything else is derived state or transient
session state.

## Entities (existing — reused)

### BalanceEvent
The source of truth for balance. Spending appends a new row.

| Field | Type | Notes |
|---|---|---|
| `id` | `UUID` | Identity |
| `amountDelta` | `Double` | **Negative** for a spend (e.g., `-12.50`); positive deltas came from import |
| `note` | `String` | e.g., `"Spent"` for a manual decrement |
| `timestamp` | `Date` | When the change was recorded; drives reverse-chronological history |
| `card` | `Card?` | Owning card |

**Validation (enforced in `BalanceService`, not the model):**
- A spend's magnitude MUST satisfy `0 < amount <= card.cachedBalance`.
- "Used it all" sets `amount = card.cachedBalance`.

> If `BalanceEvent` lacks a `timestamp`/`note` field today, add it additively (no migration concern
> for an in-development store). History ordering depends on `timestamp` descending.

### Card
| Field / Derivation | Type | Notes |
|---|---|---|
| `cachedBalance` | `Double` | Running sum of `balanceEvents.amountDelta`; recomputed after each spend |
| `expirationDate` | `Date?` | Used to pick the "Use first" card |
| `balanceEvents` | `[BalanceEvent]` | History source |
| `isUsedUp` *(new, derived)* | `Bool` | `cachedBalance <= 0` — drives the "Used" visual; **not stored** |

### Merchant
| Field | Type | Notes |
|---|---|---|
| `displayName` | `String` | Target of vault search (case/diacritic-insensitive partial match) |
| `cards` | `[Card]` | Basis for the merchant carousel and combined balance |

Merchant grouping remains a **presentation-layer query** (constitution III) — no new stored
relationship is introduced.

## Transient / session state (not persisted)

### VaultLockController (ObservableObject)
| Member | Type | Notes |
|---|---|---|
| `isLocked` | `@Published Bool` | Gates the vault UI; starts `true` on cold launch (unless UI-testing) |
| `lastBackgroundedAt` | `Date?` | Stamp set on `.background`; compared on `.active` against the 30s grace window |

This is app/session state, not a SwiftData model — consistent with the lean data model.

## Derived values (computed, not stored)

- **Card balance / home total**: sum of `BalanceEvent.amountDelta` (existing `recomputeBalance()`).
- **`Card.isUsedUp`**: `cachedBalance <= 0`.
- **Combined merchant balance**: `Σ card.cachedBalance` over the merchant's cards.
- **"Use first" card**: the card with the earliest non-nil `expirationDate` in the group; `nil` when
  no card in the group has an expiration date.
- **Filtered vault**: cards whose `merchant.displayName` matches the active search text.

## State transitions

```text
Card balance:   [active: cachedBalance > 0]  --recordSpend-->  [active]  (amount < balance)
                [active]                      --recordSpend / "Used it all"-->  [usedUp: cachedBalance == 0]

Vault lock:     [locked] --authenticate success--> [unlocked]
                [unlocked] --background > 30s, then active--> [locked]
                [unlocked] --background <= 30s, then active--> [unlocked]
                [any]      --scenePhase != .active--> privacy cover shown (independent of lock state)
```
