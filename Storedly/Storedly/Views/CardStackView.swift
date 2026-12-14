import SwiftUI

/// One vault-stack entry: all of a merchant's cards, collapsed behind a single
/// face card. Cards without a merchant each form their own group.
struct MerchantCardGroup: Identifiable {
    /// Non-empty, ordered by `addedAt`.
    let cards: [Card]

    var id: UUID { cards[0].merchant?.id ?? cards[0].id }
    var merchant: Merchant? { cards[0].merchant }

    /// The card shown as the group's face — the soonest-to-expire one, since
    /// that's the card the user should redeem first.
    var faceCard: Card {
        MerchantGroupingService.useFirst(in: cards) ?? cards[0]
    }

    var hasMultipleCards: Bool { cards.count > 1 }

    /// Total credit across every card in the group.
    var combinedBalance: Double {
        MerchantGroupingService.combinedBalance(of: cards)
    }
}

struct CardStackView: View {
    let groups: [MerchantCardGroup]
    var onGroupTap: ((MerchantCardGroup) -> Void)? = nil

    private let peek = DesignTokens.Layout.cardPeek
    private let cardHeight = DesignTokens.Layout.cardHeight

    var body: some View {
        let stackHeight = cardHeight + CGFloat(max(groups.count - 1, 0)) * peek

        ZStack(alignment: .top) {
            // Wallet-style stacking: each card overlaps the one above it, so
            // every covered card peeks its labeled top edge (merchant name).
            // Declaration order doubles as z-order — SwiftUI draws later views
            // on top and hit-tests them first, so taps on each visible strip
            // reach the right card without any zIndex bookkeeping.
            ForEach(Array(groups.enumerated()), id: \.element.id) { index, group in
                ZStack(alignment: .top) {
                    stackedEdges(for: group)

                    CardView(card: group.faceCard,
                             index: index,
                             stackCount: group.cards.count,
                             groupBalance: group.hasMultipleCards ? group.combinedBalance : nil)
                        .contentShape(RoundedRectangle(cornerRadius: DesignTokens.Layout.cardRadius,
                                                       style: .continuous))
                        .onTapGesture {
                            onGroupTap?(group)
                        }
                }
                .offset(y: CGFloat(index) * peek)
            }
        }
        // .offset doesn't affect layout, so the ZStack's intrinsic height is a
        // single card. Pin it to the top of the full-stack frame — the default
        // center alignment floats the cards down, leaving a gap above and
        // pushing the bottom cards under the floating search bar.
        .frame(height: stackHeight, alignment: .top)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("vault-card-stack")
    }

    /// Slivers of the cards collapsed behind the face card, peeking above its
    /// top edge so a merchant holding several cards reads as a physical stack
    /// without having to parse the count badge. Purely decorative — hidden from
    /// accessibility so the group still exposes exactly one card element.
    @ViewBuilder
    private func stackedEdges(for group: MerchantCardGroup) -> some View {
        let depthCount = min(group.cards.count - 1, 2)
        if depthCount > 0 {
            let name = group.faceCard.merchant?.displayName ?? "Gift Card"
            let base = MerchantColorService.backgroundColor(for: name)
            // Deepest sliver first so nearer ones paint over it.
            ForEach(Array((1...depthCount).reversed()), id: \.self) { depth in
                RoundedRectangle(cornerRadius: DesignTokens.Layout.cardRadius, style: .continuous)
                    .fill(base.adjustBrightness(by: -0.07 * Double(depth)))
                    .frame(width: DesignTokens.Layout.cardWidth - CGFloat(depth) * 20,
                           height: cardHeight)
                    .offset(y: -CGFloat(depth) * 7)
                    .shadow(color: DesignTokens.Shadow.soft, radius: 3, y: -1)
            }
            .accessibilityHidden(true)
        }
    }
}
