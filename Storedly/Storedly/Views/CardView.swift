import SwiftUI
import UIKit

struct CardView: View {
    /// How much of the card's real data the face renders.
    enum Style {
        /// Vault stack face: merchant, balance, number, expiry. No scannable
        /// codes — the vault is the first thing visible after unlock and is
        /// routinely on screen in public.
        case compact
        /// Detail contexts (merchant page, card detail): additionally renders
        /// the primary barcode/QR and full number on a white strip, like the
        /// physical card. The PIN is never rendered on the face.
        case redemption
    }

    let card: Card
    let index: Int
    /// Number of cards collapsed behind this one in the vault stack (same
    /// merchant). Values above 1 render a count badge.
    var stackCount: Int = 1
    /// When this face stands for a whole merchant group, the combined balance
    /// across every card in that group. Shown as the hero figure instead of the
    /// face card's own balance so the vault reads the merchant's total worth.
    var groupBalance: Double? = nil
    var style: Style = .compact
    /// Called when a specific code on the redemption strip is tapped, so the
    /// parent can open that exact code fullscreen (not just the first one).
    var onCodeTap: ((Barcode) -> Void)? = nil

    @State private var wideCodeImage: UIImage?
    @State private var squareCodeImage: UIImage?

    private var merchantName: String {
        card.merchant?.displayName ?? "Gift Card"
    }

    /// Whether this face summarizes multiple cards for one merchant.
    private var isGroup: Bool {
        stackCount > 1 && groupBalance != nil
    }

    /// First letter of the merchant, used as a large translucent monogram
    /// watermark so each card carries a bit of the merchant's identity.
    private var monogram: String {
        let letter = merchantName.trimmingCharacters(in: .whitespaces).first
        return letter.map { String($0).uppercased() } ?? "•"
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

    private static func isSquare(_ barcode: Barcode) -> Bool {
        switch Barcode.Symbology(rawValue: barcode.symbology) ?? .unknown {
        case .qr, .microQR, .aztec, .dataMatrix:
            return true
        default:
            return false
        }
    }

    /// First wide (1D) code — rendered as a scannable strip with the number.
    private var wideBarcode: Barcode? {
        card.barcodes.first { !Self.isSquare($0) }
    }

    /// First square (2D) code — rendered as a compact tile.
    private var squareBarcode: Barcode? {
        card.barcodes.first { Self.isSquare($0) }
    }

    private var showsRedemptionStrip: Bool {
        style == .redemption && !card.barcodes.isEmpty
    }

    private var balanceText: String {
        let amount = groupBalance ?? card.cachedBalance
        return amount.formatted(.currency(code: Locale.current.currency?.identifier ?? "USD"))
    }

    private var cardNumberText: String {
        card.fullCardNumber ?? "No number"
    }

    /// The identifier printed beside the code on the redemption strip: the
    /// stored card number when there is one, else the barcode's own payload.
    private var stripNumberText: String? {
        card.fullCardNumber ?? (wideBarcode ?? squareBarcode)?.value
    }

    private var expiryText: String {
        guard let date = card.expirationDate else { return "No expiry" }
        return date.formatted(.dateTime.month().year())
    }

    /// Bottom-right meta on the compact face. A group's face card is the
    /// soonest-to-expire one, so its date is labelled as the group's next
    /// deadline rather than a plain expiry.
    private var compactExpiryText: String {
        guard isGroup, let date = card.expirationDate else { return expiryText }
        return "First expires \(date.formatted(.dateTime.month().year()))"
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

            // Oversized merchant monogram bleeding off the trailing edge — a
            // subtle watermark giving each card its own identity. Kept
            // vertically centered so it still reads on a stacked card, where
            // only the top strip is visible.
            Text(monogram)
                .font(.system(size: 124, weight: .heavy, design: .rounded))
                .foregroundStyle(foreground.opacity(0.13))
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .trailing)
                .offset(x: 18)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .top) {
                    Text(merchantName)
                        .font(.system(.title3, design: .rounded).weight(.bold))
                        .foregroundStyle(foreground)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                        .accessibilityIdentifier("card-merchant-\(card.id)")
                    Spacer(minLength: 8)
                    if stackCount > 1 {
                        HStack(spacing: 4) {
                            Image(systemName: "rectangle.stack.fill")
                                .font(.system(size: 10, weight: .bold))
                            Text("\(stackCount) CARDS")
                                .font(.caption2.weight(.bold))
                                .tracking(0.5)
                        }
                        .foregroundStyle(foreground)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Capsule().fill(foreground.opacity(0.20)))
                        .overlay(Capsule().strokeBorder(foreground.opacity(0.25), lineWidth: 0.5))
                        .accessibilityIdentifier("card-group-count-\(index)")
                    }
                    if hasBarcode && !showsRedemptionStrip {
                        Image(systemName: "barcode")
                            .font(.system(size: 18, weight: .medium))
                            .foregroundStyle(foreground.opacity(0.85))
                    }
                }

                if showsRedemptionStrip {
                    Spacer(minLength: 8)

                    HStack(alignment: .firstTextBaseline) {
                        Text(balanceText)
                            .font(DesignTokens.Typography.money(26))
                            .foregroundStyle(foreground)
                            .accessibilityIdentifier("card-balance-\(card.id)")
                        Spacer()
                        Text(expiryText)
                            .font(.caption.weight(.medium))
                            .foregroundStyle(foreground.opacity(0.85))
                            .accessibilityIdentifier("card-expiry-\(card.id)")
                    }

                    Spacer(minLength: 10)

                    redemptionStrip
                } else {
                    // Balance rides directly under the merchant name so the
                    // vault's visible strip carries both, which lets the stack
                    // overlap tightly without hiding either. A merchant group
                    // leads with its combined worth; the qualifier sits inline
                    // to keep the figure on one line.
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Text(balanceText)
                            .font(DesignTokens.Typography.money(34))
                            .foregroundStyle(foreground)
                            .accessibilityIdentifier("card-balance-\(card.id)")

                        if isGroup {
                            Text("COMBINED")
                                .font(.system(size: 10, weight: .bold, design: .rounded))
                                .tracking(1.1)
                                .foregroundStyle(foreground.opacity(0.75))
                                .accessibilityIdentifier("card-group-balance-label-\(index)")
                        }
                    }
                    .padding(.top, 4)

                    Spacer(minLength: 12)

                    HStack(alignment: .bottom) {
                        // For a group the face card's own number would be
                        // misleading — name the span of cards instead.
                        Text(isGroup ? "\(stackCount) cards combined" : cardNumberText)
                            .font(isGroup ? .subheadline.weight(.medium)
                                          : .subheadline.monospaced())
                            .foregroundStyle(foreground.opacity(0.85))
                            .lineLimit(1)
                            .minimumScaleFactor(0.6)
                            .accessibilityIdentifier("card-last4-\(card.id)")
                        Spacer()
                        Text(compactExpiryText)
                            .font(.caption.weight(.medium))
                            .foregroundStyle(foreground.opacity(0.85))
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                            .accessibilityIdentifier("card-expiry-\(card.id)")
                    }
                }
            }
            .padding(showsRedemptionStrip ? 16 : 22)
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
        .task(id: "\(wideBarcode?.id.uuidString ?? "")|\(squareBarcode?.id.uuidString ?? "")") {
            guard showsRedemptionStrip else {
                wideCodeImage = nil
                squareCodeImage = nil
                return
            }
            // Rendered at 2x display width so bars stay sharp after scaling.
            wideCodeImage = wideBarcode.flatMap {
                BarcodeRenderingService.image(for: $0, targetWidth: 620)
            }
            squareCodeImage = squareBarcode.flatMap {
                BarcodeRenderingService.image(for: $0, targetWidth: 200)
            }
        }
    }

    // MARK: - Redemption strip
    //
    // White panel mirroring the printed area of the physical card: the code
    // plus its number. Purely a preview — tapping the card opens the
    // full-brightness fullscreen version that registers actually scan.

    private var redemptionStrip: some View {
        Group {
            if wideBarcode != nil && squareBarcode != nil {
                // Both kinds: 1D strip + number on the left, 2D tile on the right.
                HStack(spacing: 12) {
                    wideCodeColumn
                    squareCodeTile(size: 60)
                }
                .padding(10)
            } else if wideBarcode != nil {
                wideCodeColumn
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
            } else {
                HStack(spacing: 12) {
                    squareCodeTile(size: 64)
                    VStack(alignment: .leading, spacing: 4) {
                        if let number = stripNumberText {
                            Text(number)
                                .font(.footnote.monospaced().weight(.semibold))
                                .foregroundStyle(.black)
                                .lineLimit(2)
                                .minimumScaleFactor(0.6)
                        }
                        Text("Tap to scan at register")
                            .font(.caption2)
                            .foregroundStyle(.black.opacity(0.5))
                    }
                    Spacer(minLength: 0)
                }
                .padding(10)
            }
        }
        .frame(maxWidth: .infinity)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(.white)
        )
        .accessibilityIdentifier("card-redemption-strip-\(card.id)")
    }

    /// 1D barcode over the printed number. Tapping opens that code fullscreen.
    private var wideCodeColumn: some View {
        VStack(spacing: 4) {
            if let image = wideCodeImage {
                Image(uiImage: image)
                    .resizable()
                    .interpolation(.none)
                    .scaledToFit()
                    .frame(maxWidth: .infinity)
                    .frame(height: 40)
            }
            if let number = stripNumberText {
                Text(number)
                    .font(.caption2.monospaced().weight(.semibold))
                    .foregroundStyle(.black)
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
            }
        }
        .contentShape(Rectangle())
        .onTapGesture {
            if let barcode = wideBarcode {
                onCodeTap?(barcode)
            }
        }
    }

    /// 2D code tile. Tapping opens that code fullscreen.
    @ViewBuilder
    private func squareCodeTile(size: CGFloat) -> some View {
        if let image = squareCodeImage {
            Image(uiImage: image)
                .resizable()
                .interpolation(.none)
                .scaledToFit()
                .frame(width: size, height: size)
                .contentShape(Rectangle())
                .onTapGesture {
                    if let barcode = squareBarcode {
                        onCodeTap?(barcode)
                    }
                }
        }
    }
}
