# Implementation Plan: Card Vault + Home Screen

**Branch**: `001-card-vault-home` | **Date**: 2026-06-14 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `specs/001-card-vault-home/spec.md`

## Summary

Build the foundation of Stored: all six SwiftData models with CryptoKit field-level encryption for card numbers and PINs, a vertical overlapping card stack home screen, a count-up hero total (Reduce Motion aware), merchant brand colors with deterministic HSL fallback for unknowns, contrast-aware card text, and an empty vault state. UI tests are included from the start to enable regression detection and screenshot capture.

## Technical Context

**Language/Version**: Swift 5.9+, iOS 17+

**Primary Dependencies**: SwiftUI, SwiftData, CloudKit, CryptoKit, Core Image (barcode generation — future), XCTest + XCUITest

**Storage**: SwiftData (local) + CloudKit (sync via `ModelConfiguration(cloudKitDatabase: .automatic)`)

**Testing**: XCTest (unit), XCUITest (UI/regression/screenshot)

**Target Platform**: iOS 17+, iPhone (primary), iPad (adaptive)

**Project Type**: Mobile app (native iOS)

**Performance Goals**: Home screen renders in < 1s with 10 cards; count-up animation completes in ≤ 1.5s; cold launch to interactive state < 2s

**Constraints**: Offline-capable (SwiftData local store), WCAG AA contrast (4.5:1) on all card text, no plaintext sensitive data in any persisted record

**Scale/Scope**: Single user, up to hundreds of cards; ~100 bundled merchant color entries

## Constitution Check

*GATE: Must pass before implementation. Re-checked post-design below.*

| Principle | Status | Notes |
|-----------|--------|-------|
| I. Native-First | ✅ PASS | SwiftUI, SwiftData, CloudKit, CryptoKit — all Apple-native |
| II. Privacy & Encryption | ✅ PASS | AES-GCM via CryptoKit; key in Keychain; no plaintext card numbers or PINs in storage |
| III. Lean Data Model | ✅ PASS | Exactly the 6 constitutional entities; event-sourced balance; merchant grouping in presentation layer |
| IV. UX Delighters Ship With Feature | ✅ PASS | Count-up animation, merchant colors, contrast text, empty state copy all included in this spec |
| V. Hard V1 Scope | ✅ PASS | No out-of-scope items introduced |
| Monetization Gate | ⏳ DEFERRED | StoreKit 5-card limit deferred to a later implementation pass per spec assumption |

No violations. No complexity justifications required.

**Post-design re-check**: All entities, services, and UI contracts align with constitutional principles. CloudKit relationship optionality is a technical constraint of CloudKit, not a model design choice — no amendment needed.

## Project Structure

### Documentation (this feature)

```text
specs/001-card-vault-home/
├── plan.md              ← this file
├── research.md          ← Phase 0 output
├── data-model.md        ← Phase 1 output
├── quickstart.md        ← Phase 1 output
├── contracts/
│   └── ui-contracts.md  ← Phase 1 output
└── tasks.md             ← Phase 2 output (/speckit-tasks)
```

### Source Code

```text
StorediOS/StorediOS/
├── StorediOSApp.swift         ← ModelContainer setup (CloudKit)
├── Models/
│   ├── Card.swift
│   ├── Merchant.swift
│   ├── Barcode.swift
│   ├── ImageAsset.swift
│   ├── Reminder.swift
│   └── BalanceEvent.swift
├── Services/
│   ├── EncryptionService.swift    ← AES-GCM, Keychain key storage
│   └── MerchantColorService.swift ← Dataset lookup + HSL fallback + contrast
├── Resources/
│   └── merchants.json             ← ~100 merchant brand colors
├── DesignTokens.swift             ← canvas, accent, radius, font constants
└── Views/
    ├── HomeView.swift             ← root view, hero total, empty state branch
    ├── CardStackView.swift        ← ZStack overlapping layout
    └── CardView.swift             ← individual card face

StorediOS/StorediOSTests/
├── EncryptionServiceTests.swift
├── MerchantColorServiceTests.swift
└── BalanceDerivationTests.swift

StorediOS/StorediOSUITests/
├── HomeViewUITests.swift          ← empty state, card stack, hero total
└── CardAppearanceUITests.swift    ← merchant colors, contrast, card face layout
```

## Phase 0: Research

See [research.md](research.md). All technical unknowns resolved:

1. ✅ CryptoKit field-level encryption → AES-GCM, Keychain symmetric key, `Data` fields on model
2. ✅ SwiftData + CloudKit → `ModelConfiguration(cloudKitDatabase: .automatic)`, all relationships optional
3. ✅ Deterministic HSL color → polynomial hash % 360, fixed saturation 65%, lightness 48%
4. ✅ SwiftUI overlapping stack → ZStack + per-index `.offset(y: index * 68)` + `.zIndex`
5. ✅ Count-up animation → `withAnimation` + `@Environment(\.accessibilityReduceMotion)` guard
6. ✅ Merchant color dataset → bundled `merchants.json`, loaded once at startup
7. ✅ WCAG AA contrast → relative luminance per WCAG 2.1; choose black/white text at 4.5:1

## Phase 1: Design

### Data Model

See [data-model.md](data-model.md).

Entities: `Card`, `Merchant`, `Barcode`, `ImageAsset`, `Reminder`, `BalanceEvent`

Key design decisions:
- `encryptedCardNumber: Data?` and `encryptedPIN: Data?` — ciphertext only, never plaintext
- `Card.cachedBalance: Decimal` — derived from `SUM(balanceEvents.amountDelta)`, not source of truth
- `ImageAsset.data` — `@Attribute(.externalStorage)` to stay under CloudKit's 1MB limit
- All relationships optional at model level for CloudKit compatibility

### UI Contracts

See [contracts/ui-contracts.md](contracts/ui-contracts.md).

Key contracts:
- `HomeView` empty state: copy, no stack visible
- `HomeView` with cards: stack, hero total animates once per launch
- `CardView`: 4 data points, brand color, WCAG AA text
- Accessibility identifiers defined for full XCUITest coverage

### Testing Strategy

**Unit tests** (`StorediOSTests`):
- `EncryptionService`: round-trip, tamper detection, nil inputs
- `MerchantColorService`: known merchant lookup, HSL determinism, empty string safety, contrast ratio calculation
- `BalanceDerivation`: single event, multi-event sum, negative delta, zero balance

**UI tests** (`StorediOSUITests`):
- Empty vault: `vault-empty-state` present, `vault-card-stack` absent
- Card stack: correct element count, peek layout, card face data
- Hero total: final value correct after animation settles
- Merchant colors: card background color matches expected for known merchant
- Screenshot capture at key validation points (see [quickstart.md](quickstart.md))

XCUITest uses accessibility identifiers from [ui-contracts.md](contracts/ui-contracts.md). Screenshots are captured via `XCTAttachment` and can be exported from Xcode test results.

### Quickstart

See [quickstart.md](quickstart.md) for 6 validation scenarios and the test run command.
