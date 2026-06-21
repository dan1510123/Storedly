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

    /// Full decrypted card number, if one was stored. Used by the number-only
    /// redemption state where the cashier keys in the number manually.
    var fullCardNumber: String? {
        guard let encrypted = encryptedCardNumber,
              let decrypted = try? EncryptionService.decrypt(encrypted),
              !decrypted.isEmpty else { return nil }
        return decrypted
    }

    /// How this card is redeemed at the register, derived from what data we hold.
    enum RedemptionState {
        /// Has a scannable barcode/QR — show the full-brightness scan view.
        case scannable
        /// No barcode, but we have the card number — cashier keys it in.
        case numberOnly
        /// No barcode and no number — a physical card the user swipes/hands over.
        case physicalOnly
    }

    var redemptionState: RedemptionState {
        if !barcodes.isEmpty { return .scannable }
        if fullCardNumber != nil { return .numberOnly }
        return .physicalOnly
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
