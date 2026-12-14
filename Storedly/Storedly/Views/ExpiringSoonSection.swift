import SwiftUI

/// Home-screen list of cards with money left that expire within
/// `ExpiryService.soonWindowDays`, soonest first. Renders nothing when empty,
/// so the vault looks unchanged until something needs attention.
struct ExpiringSoonSection: View {
    let cards: [Card]
    var onSelect: (Card) -> Void

    var body: some View {
        if !cards.isEmpty {
            VStack(alignment: .leading, spacing: DesignTokens.Spacing.xs) {
                Text("EXPIRING SOON")
                    .font(DesignTokens.Typography.eyebrow)
                    .tracking(1.2)
                    .foregroundStyle(.secondary)
                    .padding(.leading, DesignTokens.Spacing.xs)

                VStack(spacing: 0) {
                    ForEach(Array(cards.enumerated()), id: \.element.id) { index, card in
                        if index > 0 {
                            Divider().padding(.leading, 52)
                        }
                        row(for: card)
                    }
                }
                .background(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(Color(.secondarySystemGroupedBackground))
                )
            }
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("vault-expiring-soon")
        }
    }

    private func row(for card: Card) -> some View {
        let name = card.merchant?.displayName ?? "Gift Card"
        let days = card.expirationDate.map { ExpiryService.daysUntil($0) } ?? 0
        let isUrgent = days <= 7

        return Button {
            onSelect(card)
        } label: {
            HStack(spacing: DesignTokens.Spacing.sm) {
                Image(systemName: isUrgent ? "exclamationmark.circle.fill" : "clock")
                    .font(.title3)
                    .foregroundStyle(isUrgent ? .orange : .secondary)
                    .frame(width: 28)

                VStack(alignment: .leading, spacing: 2) {
                    Text(name)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.primary)
                    Text(ExpiryService.relativeLabel(daysUntil: days))
                        .font(.footnote)
                        .foregroundStyle(isUrgent ? .orange : .secondary)
                }

                Spacer()

                Text(card.cachedBalance,
                     format: .currency(code: Locale.current.currency?.identifier ?? "USD"))
                    .font(DesignTokens.Typography.money(17))
                    .foregroundStyle(.primary)

                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.tertiary)
            }
            .padding(.horizontal, DesignTokens.Spacing.md)
            .padding(.vertical, 12)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("expiring-soon-row-\(card.id)")
    }
}
