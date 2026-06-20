import SwiftUI

struct CardStackView: View {
    let cards: [Card]

    private let peek = DesignTokens.Layout.cardPeek
    private let cardHeight = DesignTokens.Layout.cardHeight

    var body: some View {
        let stackHeight = cardHeight + CGFloat(max(cards.count - 1, 0)) * peek

        ZStack(alignment: .top) {
            ForEach(Array(cards.enumerated()), id: \.element.id) { index, card in
                CardView(card: card, index: index)
                    .offset(y: CGFloat(index) * peek)
                    .zIndex(Double(cards.count - index))
            }
        }
        .frame(height: stackHeight)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("vault-card-stack")
    }
}
