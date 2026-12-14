import Foundation
import SwiftData

@Model
final class Card {
    var id: UUID = UUID()
    var encryptedCardNumber: Data?
    var encryptedPIN: Data?
    var expirationDate: Date?
    var addedAt: Date = Date.now
    var cachedBalance: Double = 0.0

    var merchant: Merchant?
    @Relationship(deleteRule: .cascade) var barcodes: [Barcode] = []
    @Relationship(deleteRule: .cascade) var imageAssets: [ImageAsset] = []
    @Relationship(deleteRule: .cascade) var reminders: [Reminder] = []
    @Relationship(deleteRule: .cascade) var balanceEvents: [BalanceEvent] = []

    init(addedAt: Date = .now, merchant: Merchant? = nil) {
        self.id = UUID()
        self.addedAt = addedAt
        self.merchant = merchant
    }

    var lastFour: String? {
        guard let encrypted = encryptedCardNumber,
              let decrypted = try? EncryptionService.decrypt(encrypted),
              decrypted.count >= 4 else { return nil }
        return String(decrypted.suffix(4))
    }

    /// Full decrypted card number, if one was stored. Shown alongside any
    /// barcodes so the detail view mirrors everything printed on the
    /// physical card, not just whichever field happens to exist.
    var fullCardNumber: String? {
        guard let encrypted = encryptedCardNumber,
              let decrypted = try? EncryptionService.decrypt(encrypted),
              !decrypted.isEmpty else { return nil }
        return decrypted
    }

    /// Decrypted PIN, if one was stored.
    var pin: String? {
        guard let encrypted = encryptedPIN,
              let decrypted = try? EncryptionService.decrypt(encrypted),
              !decrypted.isEmpty else { return nil }
        return decrypted
    }

    /// True when the card has none of the data (barcodes, number, PIN) needed
    /// to redeem it in-app — the user must hand over the physical card.
    var isPhysicalOnly: Bool {
        barcodes.isEmpty && fullCardNumber == nil && pin == nil
    }

    /// A card whose balance has been fully spent. Derived from the event-sourced
    /// balance — never a stored flag. Drives the "used" visual treatment.
    var isUsedUp: Bool {
        cachedBalance <= 0
    }

    func recomputeBalance() {
        cachedBalance = balanceEvents.reduce(0) { $0 + $1.amountDelta }
    }
}
