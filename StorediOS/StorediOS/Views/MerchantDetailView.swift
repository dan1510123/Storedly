import SwiftUI

struct MerchantDetailView: View {
    let merchant: Merchant
    let cards: [Card]
    @Environment(\.dismiss) private var dismiss
    @State private var selection = 0

    private var orderedCards: [Card] {
        cards.sorted { $0.addedAt < $1.addedAt }
    }

    private var combinedBalanceText: String {
        let total = MerchantGroupingService.combinedBalance(of: cards)
        return total.formatted(.currency(code: Locale.current.currency?.identifier ?? "USD"))
    }

    private var useFirstID: UUID? {
        MerchantGroupingService.useFirst(in: cards)?.id
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: DesignTokens.Spacing.lg) {
                VStack(spacing: DesignTokens.Spacing.xs) {
                    Text("COMBINED BALANCE")
                        .font(DesignTokens.Typography.eyebrow)
                        .tracking(1.2)
                        .foregroundStyle(.secondary)
                    Text(combinedBalanceText)
                        .font(DesignTokens.Typography.money(40))
                        .accessibilityIdentifier("merchant-combined-balance")
                }
                .padding(.top, DesignTokens.Spacing.md)

                TabView(selection: $selection) {
                    ForEach(Array(orderedCards.enumerated()), id: \.element.id) { index, card in
                        cardPage(card: card, index: index)
                            .tag(index)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .always))
                .frame(height: DesignTokens.Layout.cardHeight + 80)

                Spacer()
            }
            .onAppear {
                // Open on the soonest-to-expire card so its "Use first" badge is
                // visible immediately.
                if let id = useFirstID,
                   let index = orderedCards.firstIndex(where: { $0.id == id }) {
                    selection = index
                }
            }
            .frame(maxWidth: .infinity)
            .background(DesignTokens.Color.canvas.ignoresSafeArea())
            .navigationTitle(merchant.displayName)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .accessibilityIdentifier("merchant-detail-view")
    }

    private func cardPage(card: Card, index: Int) -> some View {
        VStack(spacing: DesignTokens.Spacing.sm) {
            if card.id == useFirstID {
                Text("USE FIRST")
                    .font(.caption2.weight(.bold))
                    .tracking(0.5)
                    .foregroundStyle(.white)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Capsule().fill(DesignTokens.Color.accent))
                    .accessibilityIdentifier("merchant-use-first-badge")
            }
            CardView(card: card, index: index)
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("merchant-card-page-\(index)")
    }
}
