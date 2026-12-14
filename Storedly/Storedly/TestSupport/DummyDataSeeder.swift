import SwiftData
import Foundation

// Only used when app is launched with UI_TESTING_WITH_CARDS launch argument.
struct DummyDataSeeder {
    static func seed(into context: ModelContext) {
        let cards: [(merchant: String, balance: Double, last4: String, expiry: DateComponents?)] = [
            ("Starbucks",  45.00,  "3821", DateComponents(year: 2026, month: 12)),
            ("Target",    125.00,  "7749", DateComponents(year: 2027, month: 3)),
            ("Amazon",     78.50,  "4412", nil),
            ("Nike",       30.00,  "9901", DateComponents(year: 2025, month: 9)),
            ("Best Buy",  200.00,  "6634", DateComponents(year: 2028, month: 6)),
            // Extra Starbucks cards → "Starbucks" merchant has 3 cards with
            // differing expirations (one with none) for the merchant-detail /
            // "use first" tests. The 2026-03 card is the soonest-to-expire.
            ("Starbucks",  25.00,  "2200", DateComponents(year: 2026, month: 3)),
            ("Starbucks",  10.00,  "3050", nil),
        ]

        // Reuse one Merchant instance per name so a merchant can own multiple cards.
        var merchants: [String: Merchant] = [:]
        let base = Date.now
        var firstCard: Card?
        for (index, entry) in cards.enumerated() {
            let merchant = merchants[entry.merchant] ?? {
                let m = Merchant(displayName: entry.merchant)
                context.insert(m)
                merchants[entry.merchant] = m
                return m
            }()

            // Distinct, increasing addedAt so the @Query(sort:) order is deterministic
            // and the first (barcoded) Starbucks card stays at the top of the stack.
            let card = Card(addedAt: base.addingTimeInterval(Double(index)), merchant: merchant)
            card.cachedBalance = entry.balance

            if let comps = entry.expiry {
                card.expirationDate = Calendar.current.date(from: comps)
            }
            // Opt-in so existing layout-sensitive tests keep their stack
            // position: Best Buy expires in 5 days → "Expiring Soon" section.
            if entry.merchant == "Best Buy",
               CommandLine.arguments.contains("UI_TESTING_EXPIRING_SOON") {
                card.expirationDate = Calendar.current.date(
                    byAdding: .day, value: 5, to: Calendar.current.startOfDay(for: .now))
            }

            if let encrypted = try? EncryptionService.encrypt("4111111111111111\(entry.last4)") {
                card.encryptedCardNumber = encrypted
            }

            // Target also has a PIN, exercising the reveal-PIN section alongside its number.
            if entry.merchant == "Target", let encryptedPIN = try? EncryptionService.encrypt("4821") {
                card.encryptedPIN = encryptedPIN
            }

            let loadEvent = BalanceEvent(amountDelta: entry.balance, note: "Initial load", card: card)
            context.insert(loadEvent)
            card.balanceEvents.append(loadEvent)

            context.insert(card)
            merchant.cards.append(card)

            // Amazon carries both a barcode and a QR code, exercising the
            // multi-code redemption section alongside its number.
            if entry.merchant == "Amazon" {
                let barcode = Barcode(symbology: "code128", value: "AMZ-991-2024", card: card)
                let qr = Barcode(symbology: "qr", value: "https://amazon.com/gc/AMZ-991-2024", card: card)
                context.insert(barcode)
                context.insert(qr)
                card.barcodes.append(contentsOf: [barcode, qr])
            }

            if firstCard == nil { firstCard = card }
        }

        // Seed a Code128 barcode on the first card (Starbucks) for barcode display tests
        if let firstCard {
            let barcode = Barcode(symbology: "code128", value: "SBX-045-2024", card: firstCard)
            context.insert(barcode)
            firstCard.barcodes.append(barcode)
        }

        try? context.save()
    }
}
