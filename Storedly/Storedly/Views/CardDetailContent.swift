import SwiftUI
import SwiftData
import UIKit

/// Everything shown about a single card below its visual: redemption
/// (barcode / number / PIN), mark-spent, detail rows, balance history, and the
/// backup photo. Shared by `CardDetailView` and the inline per-card details in
/// `MerchantDetailView`, so a card reads the same whether it stands alone or
/// lives in a merchant group.
struct CardDetailContent: View {
    let card: Card

    @State private var selectedBarcode: Barcode?
    @State private var didCopyNumber = false
    @State private var showingMarkSpent = false
    @State private var isPINRevealed = false
    @State private var showingOriginalPhoto = false

    var body: some View {
        VStack(spacing: DesignTokens.Spacing.lg) {
            redemptionSection

            markSpentButton

            detailsCard

            BalanceHistoryView(card: card)

            originalPhotoSection
        }
        .fullScreenCover(item: $selectedBarcode) { barcode in
            BarcodeDisplayView(barcode: barcode)
        }
        .sheet(isPresented: $showingMarkSpent) {
            MarkSpentView(card: card)
        }
        .fullScreenCover(isPresented: $showingOriginalPhoto) {
            if let image = originalPhoto {
                OriginalPhotoView(image: image)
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

    // MARK: - Redemption
    //
    // Mirrors everything printed on the physical card: barcode(s)/QR, the
    // card number, and a PIN, whichever of those the card actually has.
    // These aren't mutually exclusive, so all present pieces are shown together.

    @ViewBuilder
    private var redemptionSection: some View {
        if card.isPhysicalOnly {
            physicalOnlyCard
        } else {
            VStack(spacing: DesignTokens.Spacing.md) {
                if !card.barcodes.isEmpty {
                    codesSection
                }
                if card.fullCardNumber != nil {
                    numberOnlyCard
                }
                if card.pin != nil {
                    pinCard
                }
            }
        }
    }

    @ViewBuilder
    private var codesSection: some View {
        if card.barcodes.count == 1, let barcode = card.barcodes.first {
            Button {
                selectedBarcode = barcode
            } label: {
                Label("Scan at Register", systemImage: "barcode.viewfinder")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
            }
            .buttonStyle(.borderedProminent)
            .tint(DesignTokens.Color.accent)
            .clipShape(Capsule())
            .padding(.horizontal, DesignTokens.Layout.screenPadding)
            .accessibilityIdentifier("card-show-barcode-button")
        } else {
            VStack(spacing: DesignTokens.Spacing.sm) {
                ForEach(card.barcodes) { barcode in
                    Button {
                        selectedBarcode = barcode
                    } label: {
                        let symbologyName = (Barcode.Symbology(rawValue: barcode.symbology) ?? .unknown).displayName
                        Label("Scan \(symbologyName)", systemImage: "barcode.viewfinder")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 16)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(DesignTokens.Color.accent)
                    .clipShape(Capsule())
                    .accessibilityIdentifier("card-show-barcode-button-\(barcode.id)")
                }
            }
            .padding(.horizontal, DesignTokens.Layout.screenPadding)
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

    private var pinCard: some View {
        VStack(spacing: DesignTokens.Spacing.sm) {
            Text("PIN")
                .font(.subheadline)
                .foregroundStyle(.secondary)

            Group {
                if isPINRevealed {
                    Text(card.pin ?? "—")
                        .textSelection(.enabled)
                } else {
                    Text(String(repeating: "•", count: card.pin?.count ?? 4))
                        .textSelection(.disabled)
                }
            }
            .font(.title3.monospaced().weight(.semibold))
            .multilineTextAlignment(.center)
            .accessibilityIdentifier("card-pin-display")

            Button {
                withAnimation { isPINRevealed.toggle() }
            } label: {
                Label(isPINRevealed ? "Hide PIN" : "Show PIN",
                      systemImage: isPINRevealed ? "eye.slash" : "eye")
                    .font(.subheadline.weight(.medium))
            }
            .tint(DesignTokens.Color.accent)
            .accessibilityIdentifier("card-reveal-pin-button")
        }
        .frame(maxWidth: .infinity)
        .padding(DesignTokens.Spacing.md)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Color(.secondarySystemGroupedBackground))
        )
        .padding(.horizontal, DesignTokens.Layout.screenPadding)
        .accessibilityIdentifier("card-pin-view")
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

    // MARK: - Original photo
    //
    // Last-resort backup: the photo captured when the card was scanned. Lives
    // at the very bottom of the page so it's out of the way until barcodes and
    // numbers have failed and the user needs to show the actual card.

    private var originalPhoto: UIImage? {
        card.imageAssets
            .sorted { $0.createdAt < $1.createdAt }
            .last
            .flatMap { UIImage(data: $0.data) }
    }

    @ViewBuilder
    private var originalPhotoSection: some View {
        if let photo = originalPhoto {
            VStack(spacing: DesignTokens.Spacing.sm) {
                Text("ORIGINAL PHOTO")
                    .font(DesignTokens.Typography.eyebrow)
                    .tracking(1.2)
                    .foregroundStyle(.secondary)

                Button {
                    showingOriginalPhoto = true
                } label: {
                    Image(uiImage: photo)
                        .resizable()
                        .scaledToFit()
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("View original card photo full screen")

                Text("Photo saved when this card was added — show it at the register if scanning fails.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
            .padding(.horizontal, DesignTokens.Layout.screenPadding)
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("card-original-photo-section")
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
        card.fullCardNumber ?? "—"
    }

    private var expiryText: String? {
        card.expirationDate?.formatted(.dateTime.month().year())
    }
}

// MARK: - Deletion

/// Card deletion shared by the standalone detail sheet and the merchant page.
enum CardDeletion {
    static func delete(_ card: Card, from context: ModelContext) {
        for reminder in card.reminders {
            NotificationService.cancel(identifier: reminder.notificationId)
        }

        // The merchant is intentionally kept even when this was its last card:
        // the presenting MerchantDetailView would otherwise be left holding a
        // deleted model. An empty merchant never shows in the vault and is
        // reused if a card with its name is re-added.
        card.merchant?.cards.removeAll { $0.id == card.id }
        context.delete(card) // cascades barcodes, images, reminders, balance events

        try? context.save()
    }
}

// MARK: - Fullscreen photo viewer

/// Fullscreen presentation of the backup card photo, on black at maximum
/// legibility for handing the phone to a cashier.
private struct OriginalPhotoView: View {
    let image: UIImage
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ZStack {
                Color.black.ignoresSafeArea()
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") { dismiss() }
                        .tint(.white)
                }
            }
            .toolbarBackground(.black, for: .navigationBar)
        }
        .accessibilityIdentifier("card-original-photo-fullscreen")
    }
}
