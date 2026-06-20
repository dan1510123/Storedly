import SwiftUI

struct CardDetailView: View {
    let card: Card
    @Environment(\.dismiss) private var dismiss
    @State private var selectedBarcode: Barcode?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: DesignTokens.Spacing.lg) {
                    CardView(card: card, index: 0)
                        .padding(.top, DesignTokens.Spacing.md)

                    if !card.barcodes.isEmpty {
                        Button {
                            selectedBarcode = card.barcodes.first
                        } label: {
                            Label("Scan at Register", systemImage: "barcode.viewfinder")
                                .font(.headline)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 16)
                                .background(DesignTokens.Color.accent)
                                .foregroundStyle(.white)
                                .clipShape(Capsule())
                        }
                        .padding(.horizontal, DesignTokens.Layout.screenPadding)
                        .accessibilityIdentifier("card-show-barcode-button")
                    }

                    detailsCard

                    Spacer(minLength: 0)
                }
                .padding(.bottom, DesignTokens.Spacing.lg)
            }
            .background(DesignTokens.Color.canvas.ignoresSafeArea())
            .navigationTitle(card.merchant?.displayName ?? "Gift Card")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .fullScreenCover(item: $selectedBarcode) { barcode in
                BarcodeDisplayView(barcode: barcode)
            }
        }
    }

    // MARK: - Details

    private var detailsCard: some View {
        VStack(spacing: 0) {
            detailRow(label: "Balance", value: balanceText)
            Divider().padding(.leading, DesignTokens.Spacing.md)
            detailRow(label: "Card Number", value: cardNumberText)
            if let expiry = expiryText {
                Divider().padding(.leading, DesignTokens.Spacing.md)
                detailRow(label: "Expires", value: expiry)
            }
            Divider().padding(.leading, DesignTokens.Spacing.md)
            detailRow(label: "Added", value: card.addedAt.formatted(date: .abbreviated, time: .omitted))
        }
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Color(.secondarySystemGroupedBackground))
        )
        .padding(.horizontal, DesignTokens.Layout.screenPadding)
    }

    private func detailRow(label: String, value: String) -> some View {
        HStack {
            Text(label)
                .foregroundStyle(.secondary)
            Spacer()
            Text(value)
                .foregroundStyle(.primary)
                .fontWeight(.medium)
        }
        .font(.subheadline)
        .padding(.horizontal, DesignTokens.Spacing.md)
        .padding(.vertical, 14)
    }

    private var balanceText: String {
        card.cachedBalance.formatted(.currency(code: Locale.current.currency?.identifier ?? "USD"))
    }

    private var cardNumberText: String {
        card.lastFour.map { "•••• \($0)" } ?? "—"
    }

    private var expiryText: String? {
        card.expirationDate?.formatted(.dateTime.month().year())
    }
}
