import SwiftUI
import UIKit

struct CardDetailView: View {
    let card: Card
    @Environment(\.dismiss) private var dismiss
    @State private var selectedBarcode: Barcode?
    @State private var didCopyNumber = false
    @State private var showingMarkSpent = false
    @State private var showingMerchant = false

    private var merchantCardCount: Int {
        card.merchant?.cards.count ?? 0
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: DesignTokens.Spacing.lg) {
                    CardView(card: card, index: 0)
                        .padding(.top, DesignTokens.Spacing.md)

                    redemptionSection

                    markSpentButton

                    if merchantCardCount > 1 {
                        openMerchantButton
                    }

                    detailsCard

                    BalanceHistoryView(card: card)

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
            .sheet(isPresented: $showingMarkSpent) {
                MarkSpentView(card: card)
            }
            .sheet(isPresented: $showingMerchant) {
                if let merchant = card.merchant {
                    MerchantDetailView(merchant: merchant, cards: merchant.cards)
                }
            }
        }
    }

    // MARK: - Mark spent

    private var markSpentButton: some View {
        Button {
            showingMarkSpent = true
        } label: {
            Label("Mark Amount Spent", systemImage: "minus.circle")
                .font(.headline)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
        }
        .buttonStyle(.bordered)
        .tint(DesignTokens.Color.accent)
        .clipShape(Capsule())
        .padding(.horizontal, DesignTokens.Layout.screenPadding)
        .disabled(card.isUsedUp)
        .accessibilityIdentifier("card-mark-spent-button")
    }

    private var openMerchantButton: some View {
        Button {
            showingMerchant = true
        } label: {
            Label("View all \(merchantCardCount) \(card.merchant?.displayName ?? "") cards",
                  systemImage: "rectangle.stack")
                .font(.subheadline.weight(.medium))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
        }
        .tint(DesignTokens.Color.accent)
        .padding(.horizontal, DesignTokens.Layout.screenPadding)
        .accessibilityIdentifier("card-open-merchant-button")
    }

    // MARK: - Redemption

    @ViewBuilder
    private var redemptionSection: some View {
        switch card.redemptionState {
        case .scannable:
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

        case .numberOnly:
            numberOnlyCard

        case .physicalOnly:
            physicalOnlyCard
        }
    }

    private var numberOnlyCard: some View {
        VStack(spacing: DesignTokens.Spacing.sm) {
            Text("Give this number to the cashier")
                .font(.subheadline)
                .foregroundStyle(.secondary)

            Text(card.fullCardNumber ?? "—")
                .font(.title3.monospaced().weight(.semibold))
                .multilineTextAlignment(.center)
                .textSelection(.enabled)
                .accessibilityIdentifier("card-number-display")

            Button {
                UIPasteboard.general.string = card.fullCardNumber
                withAnimation { didCopyNumber = true }
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                    withAnimation { didCopyNumber = false }
                }
            } label: {
                Label(didCopyNumber ? "Copied" : "Copy Number",
                      systemImage: didCopyNumber ? "checkmark" : "doc.on.doc")
                    .font(.subheadline.weight(.medium))
            }
            .tint(DesignTokens.Color.accent)
            .accessibilityIdentifier("card-copy-number-button")
        }
        .frame(maxWidth: .infinity)
        .padding(DesignTokens.Spacing.md)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Color(.secondarySystemGroupedBackground))
        )
        .padding(.horizontal, DesignTokens.Layout.screenPadding)
        .accessibilityIdentifier("card-number-only-view")
    }

    private var physicalOnlyCard: some View {
        VStack(spacing: DesignTokens.Spacing.sm) {
            Image(systemName: "creditcard")
                .font(.system(size: 32))
                .foregroundStyle(DesignTokens.Color.accent)
            Text("Swipe your physical card")
                .font(.headline)
            Text("This card has no barcode or saved number. Hand it to the cashier at the register.")
                .font(.subheadline)
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(DesignTokens.Spacing.md)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Color(.secondarySystemGroupedBackground))
        )
        .padding(.horizontal, DesignTokens.Layout.screenPadding)
        .accessibilityIdentifier("card-physical-only-view")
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
