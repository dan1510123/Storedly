import Foundation
import SwiftData

// Append-only. Never edit or delete a BalanceEvent after insertion.
@Model
final class BalanceEvent {
    var id: UUID = UUID()
    var amountDelta: Double = 0.0
    var note: String?
    var occurredAt: Date = Date.now

    var card: Card?

    init(amountDelta: Double, note: String? = nil, card: Card? = nil) {
        self.id = UUID()
        self.amountDelta = amountDelta
        self.note = note
        self.occurredAt = .now
        self.card = card
    }
}
