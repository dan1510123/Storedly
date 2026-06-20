# Data Model: Card Vault + Home Screen

**Feature**: 001-card-vault-home
**Date**: 2026-06-14

---

## Entities

### Card

The central entity representing a single gift card in the vault.

| Field | Type | Notes |
|-------|------|-------|
| `id` | UUID | Primary key, auto-generated |
| `encryptedCardNumber` | Data? | AES-GCM sealed box; nil if card number not provided |
| `encryptedPIN` | Data? | AES-GCM sealed box; nil if PIN not provided |
| `expirationDate` | Date? | Card expiry; nil if no expiration |
| `addedAt` | Date | When the card was added to the vault |
| `merchant` | Merchant? | Optional relationship (required by CloudKit) |
| `barcodes` | [Barcode] | Associated scannable codes |
| `imageAssets` | [ImageAsset] | Photos of physical card |
| `reminders` | [Reminder] | Scheduled expiration reminders |
| `balanceEvents` | [BalanceEvent] | Source-of-truth balance log |
| `cachedBalance` | Decimal | Derived sum of balanceEvents; invalidated on event write |

**Validation rules**:
- At least one of `encryptedCardNumber`, `barcodes`, or `imageAssets` MUST be present for a card to be considered scannable.
- `cachedBalance` is never edited directly — it is recomputed whenever a `BalanceEvent` is inserted or deleted.
- `expirationDate`, if present, MUST be in the future at card creation (UI enforces; model does not reject).

**State transitions**:
- `active` → (expiration date passes) → `expired` (display-layer classification, not a stored field)
- `active` → (user archives) → `archived` (future V2 concern; not in scope for V1)

---

### Merchant

Represents a merchant brand. Shared across cards from the same merchant.

| Field | Type | Notes |
|-------|------|-------|
| `id` | UUID | Primary key |
| `name` | String | Normalized (lowercased, trimmed) for lookup |
| `displayName` | String | Original casing for display |
| `brandColor` | String? | Hex string from bundled dataset; nil = use HSL fallback |
| `cards` | [Card] | Inverse relationship |

**Validation rules**:
- `name` is unique per vault (enforced at insertion time).
- `brandColor`, if set, MUST be a valid 6-digit hex string (`#RRGGBB`).

---

### Barcode

A scannable code value associated with a card.

| Field | Type | Notes |
|-------|------|-------|
| `id` | UUID | Primary key |
| `symbology` | String | One of: `code128`, `code39`, `qr`, `pdf417`, `aztec` |
| `value` | String | The encoded string/number |
| `card` | Card? | Parent card (optional for CloudKit) |

**Validation rules**:
- `symbology` MUST be one of the five supported values.
- `value` MUST be non-empty.

---

### ImageAsset

A photo of a physical card, stored as external binary data.

| Field | Type | Notes |
|-------|------|-------|
| `id` | UUID | Primary key |
| `data` | Data | JPEG-compressed image; stored externally (`@Attribute(.externalStorage)`) |
| `createdAt` | Date | Capture date |
| `card` | Card? | Parent card (optional for CloudKit) |

**Notes**:
- External storage keeps CloudKit record size under the 1MB limit.
- Only one `ImageAsset` per card is expected in V1; the relationship is 1-to-many to allow future expansion.

---

### Reminder

A scheduled local notification for an expiring card.

| Field | Type | Notes |
|-------|------|-------|
| `id` | UUID | Primary key |
| `fireDate` | Date | When the notification fires |
| `notificationId` | String | System notification identifier for cancellation |
| `card` | Card? | Parent card (optional for CloudKit) |

**Validation rules**:
- `fireDate` MUST be in the future at creation.
- `notificationId` is set after the notification is scheduled; must be stored to allow cancellation.

---

### BalanceEvent

An immutable delta record in the event-sourced balance log.

| Field | Type | Notes |
|-------|------|-------|
| `id` | UUID | Primary key |
| `amountDelta` | Decimal | Positive = load/add, negative = spend |
| `note` | String? | Optional user note (e.g., "Coffee on 6/14") |
| `occurredAt` | Date | When the transaction occurred |
| `card` | Card? | Parent card (optional for CloudKit) |

**Invariants**:
- Records are append-only. No `BalanceEvent` is edited after creation.
- `Card.cachedBalance` = `SUM(balanceEvents.amountDelta)`.
- The initial card load creates the first `BalanceEvent` with a positive delta.

---

## Derived Values

| Derived Value | Source | Location |
|---------------|--------|----------|
| Current balance | `SUM(card.balanceEvents.amountDelta)` | `Card.cachedBalance` (cached) |
| Total vault balance | `SUM(all cards' cachedBalance)` | Computed in HomeView |
| Card text color | WCAG AA contrast vs `merchant.brandColor` or HSL fallback | `MerchantColorService` |
| Merchant background color | `brandColor` ?? HSL(hash(merchant.name)) | `MerchantColorService` |

---

## Entity Relationships

```
Card ─── Merchant (many-to-one)
Card ─── Barcode (one-to-many)
Card ─── ImageAsset (one-to-many)
Card ─── Reminder (one-to-many)
Card ─── BalanceEvent (one-to-many, append-only)
```

All relationships are optional at the model level to satisfy CloudKit sync requirements. Optionality is enforced at the application layer where appropriate.
