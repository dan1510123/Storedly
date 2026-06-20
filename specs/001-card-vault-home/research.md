# Research: Card Vault + Home Screen

**Feature**: 001-card-vault-home
**Date**: 2026-06-14

---

## 1. CryptoKit Field-Level Encryption for SwiftData

**Decision**: Store encrypted card numbers and PINs as `Data` properties on the `Card` model. Use a dedicated `EncryptionService` wrapping `AES.GCM` from CryptoKit. The symmetric key is generated once and stored in the iOS Keychain (not in SwiftData). Decryption happens on-demand in the presentation layer, never cached.

**Rationale**: SwiftData does not natively support encrypted property transformers as of iOS 17. Storing ciphertext as `Data` is idiomatic — the model holds opaque bytes, the service holds the encryption logic. The Keychain is the correct location for symmetric keys on iOS; storing the key in SwiftData alongside ciphertext defeats the purpose.

**Approach**:
- `encryptedCardNumber: Data?` and `encryptedPIN: Data?` on `Card`
- `EncryptionService.encrypt(_ string: String) throws -> Data`
- `EncryptionService.decrypt(_ data: Data) throws -> String`
- Key tag: `"com.stored.vault.key"` in Keychain with `kSecAttrAccessibleWhenUnlockedThisDeviceOnly`
- `AES.GCM.seal` / `AES.GCM.open` — 256-bit key, 96-bit nonce included in sealed box

**Alternatives considered**:
- `NSSecureCoding` transformer: Rejected — requires UIKit/Foundation boilerplate, doesn't integrate cleanly with SwiftData's `@Attribute` macros.
- Per-field keys: Rejected — unnecessary complexity; one vault key per device is sufficient.

---

## 2. SwiftData + CloudKit Sync Setup

**Decision**: Use `ModelContainer` with a single `ModelConfiguration` that specifies a CloudKit container identifier. All six entities are included in the schema.

**Approach**:
```
ModelContainer(
    for: Card.self, Merchant.self, Barcode.self,
         ImageAsset.self, Reminder.self, BalanceEvent.self,
    configurations: ModelConfiguration(
        cloudKitDatabase: .automatic
    )
)
```

**Constraints**:
- SwiftData + CloudKit requires all relationships to be optional (CloudKit's eventual consistency model).
- `@Attribute(.externalStorage)` SHOULD be used for `ImageAsset.data` to avoid hitting CloudKit's 1MB record size limit.
- Encrypted `Data` fields for card numbers/PINs are small (<200 bytes each) — no external storage needed.

**Alternatives considered**:
- NSPersistentCloudKitContainer: Rejected — SwiftData wraps this automatically; using it directly would undermine the SwiftData model.

---

## 3. Deterministic HSL Color from Merchant Name

**Decision**: Hash the merchant name string using a simple polynomial rolling hash, take modulo 360 for hue, fix saturation at 65%, lightness at 48%. This reliably produces saturated, mid-tone colors that are visually distinct across common merchant names.

**Algorithm**:
```
hash = merchant_name.unicodeScalars.reduce(0) { ($0 &* 31) &+ Int($1.value) }
hue = abs(hash) % 360
color = HSL(hue: hue, saturation: 0.65, lightness: 0.48)
```

**Rationale**: Deterministic (same name → same color always), no external dependency, produces consistent mid-tone colors that work with both light and dark text contrast rules.

**Alternatives considered**:
- SHA256 hash: Overkill for a color seed — cryptographic quality not needed.
- Random with seed: Same result, more complex API.

---

## 4. SwiftUI Vertical Overlapping Card Stack

**Decision**: Use a `ZStack` with `VStack`-style manual offset per card index. Each card is positioned using `.offset(y: CGFloat(index) * 68)` inside a `ZStack` with `.bottom` alignment, rendered in reverse Z-order so the top card is frontmost. The stack container height is calculated as `cardHeight + (CGFloat(count - 1) * 68)`.

**Approach**:
```
ZStack(alignment: .top) {
    ForEach(Array(cards.enumerated()), id: \.element.id) { index, card in
        CardView(card: card)
            .offset(y: CGFloat(index) * 68)
            .zIndex(Double(cards.count - index))
    }
}
.frame(height: cardHeight + CGFloat(max(cards.count - 1, 0)) * 68)
```

**Rationale**: ZStack with manual offsets is the standard SwiftUI approach for overlapping stacks. Using `.zIndex` ensures correct hit-testing order.

**Alternatives considered**:
- Custom `Layout`: More powerful but unnecessary for a static display stack.
- `ScrollView` with `LazyVStack`: Loses the overlapping effect.

---

## 5. Hero Count-Up Animation (Reduce Motion Aware)

**Decision**: Use a SwiftUI `withAnimation(.easeOut(duration: 1.2))` driving a `@State var displayedTotal: Decimal` from `0` to the actual total. Respect `@Environment(\.accessibilityReduceMotion)` — when true, set `displayedTotal` directly without animation.

**Approach**:
```swift
@Environment(\.accessibilityReduceMotion) var reduceMotion
@State private var displayedTotal: Decimal = 0

func animateTotal(to target: Decimal) {
    if reduceMotion {
        displayedTotal = target
    } else {
        withAnimation(.easeOut(duration: 1.2)) {
            displayedTotal = target
        }
    }
}
```
Trigger `animateTotal` in `.onAppear`. For `Decimal` animation, use a custom `AnimatableModifier` or convert through `Double` for the animation tick, then format at render time.

**Rationale**: `accessibilityReduceMotion` is the correct API for Reduce Motion on iOS. Running animation once on `.onAppear` satisfies the "once per launch" requirement.

**Alternatives considered**:
- `TimelineView`: More precise but unnecessary for a simple count-up.
- Timer-based: More complex, harder to cancel.

---

## 6. Merchant Color Dataset

**Decision**: Bundle a static `merchants.json` file containing ~100 US merchants with their hex brand colors. Load once at app start into a `[String: Color]` dictionary keyed by normalized merchant name (lowercased, whitespace-trimmed).

**Format**:
```json
[
  { "name": "starbucks", "color": "#00704A" },
  { "name": "target", "color": "#CC0000" },
  ...
]
```

**Rationale**: Static bundled file — no network dependency, instant lookup, trivially updatable. ~100 entries is negligible memory.

**Alternatives considered**:
- SQLite lookup table: Unnecessary for 100 entries.
- Hardcoded Swift enum: Less maintainable, harder to update without recompiling.

---

## 7. WCAG AA Contrast Calculation

**Decision**: Compute relative luminance per WCAG 2.1 spec and choose black or white text based on contrast ratio against the card background. Use white text if contrast ratio vs white ≥ 4.5, else black text.

**Algorithm**:
```
luminance(r, g, b) = 0.2126*linearize(r) + 0.7152*linearize(g) + 0.0722*linearize(b)
linearize(c) = c <= 0.04045 ? c/12.92 : ((c+0.055)/1.055)^2.4
contrast(L1, L2) = (max(L1,L2) + 0.05) / (min(L1,L2) + 0.05)
```

Use dark text if `contrast(bgLuminance, 0.0) >= 4.5`, else light text.

**Rationale**: Standard WCAG 2.1 AA threshold (4.5:1). Covers all card backgrounds including mid-tone merchant colors.
