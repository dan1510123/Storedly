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
        ]

        var firstCard: Card?
        for entry in cards {
            let merchant = Merchant(displayName: entry.merchant)
            context.insert(merchant)

            let card = Card(addedAt: .now, merchant: merchant)
            card.cachedBalance = entry.balance

            if let comps = entry.expiry {
                card.expirationDate = Calendar.current.date(from: comps)
            }

            if let encrypted = try? EncryptionService.encrypt("4111111111111111\(entry.last4)") {
                card.encryptedCardNumber = encrypted
            }

            let loadEvent = BalanceEvent(amountDelta: entry.balance, note: "Initial load", card: card)
            context.insert(loadEvent)
            card.balanceEvents.append(loadEvent)

            context.insert(card)
            merchant.cards.append(card)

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
