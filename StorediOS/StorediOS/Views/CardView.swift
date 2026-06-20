import SwiftUI

struct CardView: View {
    let card: Card
    let index: Int

    private var merchantName: String {
        card.merchant?.displayName ?? "Gift Card"
    }

    private var background: Color {
        MerchantColorService.backgroundColor(for: merchantName)
    }

    @MainActor
    private var foreground: Color {
        MerchantColorService.textColor(for: background)
    }

    private var balanceText: String {
        card.cachedBalance.formatted(.currency(code: Locale.current.currency?.identifier ?? "USD"))
    }

    private var lastFourText: String {
        card.lastFour.map { "•••• \($0)" } ?? "No number"
    }

    private var expiryText: String {
        guard let date = card.expirationDate else { return "No expiry" }
        return date.formatted(.dateTime.month().year())
    }

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: DesignTokens.Layout.cardRadius)
                .fill(background)
                .shadow(color: .black.opacity(0.15), radius: 8, x: 0, y: 4)

            VStack {
                HStack(alignment: .top) {
                    Text(merchantName)
                        .font(.headline)
                        .foregroundStyle(foreground)
                        .accessibilityIdentifier("card-merchant-\(card.id)")
                    Spacer()
                    Text(balanceText)
                        .font(DesignTokens.Typography.money(20))
                        .foregroundStyle(foreground)
                        .accessibilityIdentifier("card-balance-\(card.id)")
                }
                Spacer()
                HStack(alignment: .bottom) {
                    Text(lastFourText)
                        .font(.subheadline.monospaced())
                        .foregroundStyle(foreground.opacity(0.8))
                        .accessibilityIdentifier("card-last4-\(card.id)")
                    Spacer()
                    Text(expiryText)
                        .font(.caption)
                        .foregroundStyle(foreground.opacity(0.8))
                        .accessibilityIdentifier("card-expiry-\(card.id)")
                }
            }
            .padding(20)
        }
        .frame(width: DesignTokens.Layout.cardWidth, height: DesignTokens.Layout.cardHeight)
        .accessibilityElement(children: .ignore)
        .accessibilityIdentifier("vault-card-\(index)")
    }
}
