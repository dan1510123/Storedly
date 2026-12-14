import Foundation
import SwiftData

enum SpendError: Error, Equatable {
    case invalidAmount
    case overspend
}

/// Records spending against a card by appending negative `BalanceEvent` deltas.
/// Balance stays event-sourced — this never edits `cachedBalance` directly except
/// via `recomputeBalance()`.
enum BalanceService {
    @discardableResult
    static func recordSpend(amount: Double, on card: Card, context: ModelContext) -> Result<Void, SpendError> {
        guard amount > 0 else { return .failure(.invalidAmount) }
        guard amount <= card.cachedBalance else { return .failure(.overspend) }

        let event = BalanceEvent(amountDelta: -amount, note: "Spent", card: card)
        context.insert(event)
        card.balanceEvents.append(event)
        card.recomputeBalance()
        // Nothing left to spend, so there's nothing to be reminded about.
        if card.isUsedUp {
            ReminderScheduler.cancelAll(for: card, context: context)
        }
        try? context.save()

        refreshWidgetTotal(context: context)
        return .success(())
    }

    private static func refreshWidgetTotal(context: ModelContext) {
        let allCards = (try? context.fetch(FetchDescriptor<Card>())) ?? []
        let total = allCards.reduce(0) { $0 + $1.cachedBalance }
        WidgetDataWriter.update(total: total, count: allCards.count)
    }
}
