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

    func recomputeBalance() {
        cachedBalance = balanceEvents.reduce(0) { $0 + $1.amountDelta }
    }
}
