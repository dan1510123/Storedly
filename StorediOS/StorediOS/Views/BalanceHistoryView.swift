import SwiftUI

struct BalanceHistoryView: View {
    let card: Card

    private var events: [BalanceEvent] {
        card.balanceEvents.sorted { $0.occurredAt > $1.occurredAt }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("History")
                    .font(.headline)
                Spacer()
            }
            .padding(.horizontal, DesignTokens.Spacing.md)
            .padding(.top, DesignTokens.Spacing.md)
            .padding(.bottom, DesignTokens.Spacing.xs)

            ForEach(Array(events.enumerated()), id: \.element.id) { index, event in
                if index > 0 {
                    Divider().padding(.leading, DesignTokens.Spacing.md)
                }
                row(for: event)
            }
        }
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Color(.secondarySystemGroupedBackground))
        )
        .padding(.horizontal, DesignTokens.Layout.screenPadding)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("card-history-section")
    }

    private func row(for event: BalanceEvent) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(event.note ?? (event.amountDelta >= 0 ? "Added" : "Spent"))
                    .font(.subheadline)
                Text(event.occurredAt.formatted(date: .abbreviated, time: .omitted))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Text(signedAmount(event.amountDelta))
                .font(.subheadline.monospacedDigit().weight(.medium))
                .foregroundStyle(event.amountDelta >= 0 ? DesignTokens.Color.accent : .red)
        }
        .padding(.horizontal, DesignTokens.Spacing.md)
        .padding(.vertical, 12)
    }

    private func signedAmount(_ delta: Double) -> String {
        let code = Locale.current.currency?.identifier ?? "USD"
        let magnitude = abs(delta).formatted(.currency(code: code))
        return (delta >= 0 ? "+" : "−") + magnitude
    }
}
