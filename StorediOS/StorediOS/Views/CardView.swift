import SwiftUI

struct CardView: View {
    let card: Card
    let index: Int

    private var merchantName: String {
        card.merchant?.displayName ?? "Gift Card"
    }

    private var baseColor: Color {
        MerchantColorService.backgroundColor(for: merchantName)
    }

    private var background: LinearGradient {
        MerchantColorService.gradient(for: merchantName)
    }

    @MainActor
    private var foreground: Color {
        MerchantColorService.textColor(for: baseColor)
    }

    private var hasBarcode: Bool {
        !card.barcodes.isEmpty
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
        let shape = RoundedRectangle(cornerRadius: DesignTokens.Layout.cardRadius, style: .continuous)

        ZStack {
            shape.fill(background)

            // Soft diagonal sheen across the top-left for a glossy, premium feel.
            shape.fill(
                LinearGradient(
                    colors: [.white.opacity(0.22), .clear],
                    startPoint: .topLeading,
                    endPoint: .center
                )
            )

            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .top) {
                    Text(merchantName)
                        .font(.system(.title3, design: .rounded).weight(.bold))
                        .foregroundStyle(foreground)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                        .accessibilityIdentifier("card-merchant-\(card.id)")
                    Spacer(minLength: 8)
                    if hasBarcode {
                        Image(systemName: "barcode")
                            .font(.system(size: 18, weight: .medium))
                            .foregroundStyle(foreground.opacity(0.85))
                    }
                }

                Spacer(minLength: 12)

                Text(balanceText)
                    .font(DesignTokens.Typography.money(34))
                    .foregroundStyle(foreground)
                    .accessibilityIdentifier("card-balance-\(card.id)")

                Spacer(minLength: 12)

                HStack(alignment: .bottom) {
                    Text(lastFourText)
                        .font(.subheadline.monospaced())
                        .foregroundStyle(foreground.opacity(0.85))
                        .accessibilityIdentifier("card-last4-\(card.id)")
                    Spacer()
                    Text(expiryText)
                        .font(.caption.weight(.medium))
                        .foregroundStyle(foreground.opacity(0.85))
                        .accessibilityIdentifier("card-expiry-\(card.id)")
                }
            }
            .padding(22)
        }
        .frame(width: DesignTokens.Layout.cardWidth, height: DesignTokens.Layout.cardHeight)
        .saturation(card.isUsedUp ? 0 : 1)
        .opacity(card.isUsedUp ? 0.55 : 1)
        .overlay(
            shape.strokeBorder(.white.opacity(0.15), lineWidth: 0.5)
        )
        .clipShape(shape)
        .cardShadow()
        .accessibilityElement(children: .ignore)
        .accessibilityIdentifier("vault-card-\(index)")
        // Added after the accessibility boundary so XCUITest can address the tag.
        .overlay(alignment: .topTrailing) {
            if card.isUsedUp {
                Text("USED")
                    .font(.caption2.weight(.bold))
                    .tracking(0.5)
                    .foregroundStyle(.white)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(.black.opacity(0.55)))
                    .padding(12)
                    .accessibilityIdentifier("vault-card-used-tag")
            }
        }
    }
}
