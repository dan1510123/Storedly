import Foundation

/// Presentation-layer grouping of cards by merchant. No stored relationship is
/// introduced — these are pure queries over an existing card set.
enum MerchantGroupingService {
    /// All cards belonging to the given merchant, ordered by when they were added.
    static func cards(for merchant: Merchant, in cards: [Card]) -> [Card] {
        cards
            .filter { $0.merchant?.id == merchant.id }
            .sorted { $0.addedAt < $1.addedAt }
    }

    /// Combined balance of a group of cards.
    static func combinedBalance(of cards: [Card]) -> Double {
        cards.reduce(0) { $0 + $1.cachedBalance }
    }

    /// The card to use first: the one expiring soonest. Returns `nil` when no
    /// card in the group has an expiration date.
    static func useFirst(in cards: [Card]) -> Card? {
        cards
            .compactMap { card in card.expirationDate.map { (card, $0) } }
            .min { $0.1 < $1.1 }?
            .0
    }
}
