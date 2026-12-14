import SwiftUI
import SwiftData

struct MerchantDetailView: View {
    let merchant: Merchant
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @State private var selection = 0
    @State private var showingEdit = false
    @State private var showingDeleteConfirmation = false
    @State private var tappedBarcode: Barcode?

    /// Captured at init so the title never reads a possibly-deleted model
    /// after the merchant's last card (and the merchant) is removed.
    private let title: String

    init(merchant: Merchant) {
        self.merchant = merchant
        self.title = merchant.displayName
    }

    private var orderedCards: [Card] {
        merchant.cards.sorted { $0.addedAt < $1.addedAt }
    }

    /// The card the carousel currently rests on. Clamped so a deletion that
    /// shrinks the list never leaves the selection dangling past the end.
    private var selectedCard: Card? {
        let cards = orderedCards
        guard !cards.isEmpty else { return nil }
        return cards[min(selection, cards.count - 1)]
    }

    private var combinedBalanceText: String {
        let total = MerchantGroupingService.combinedBalance(of: orderedCards)
        return total.formatted(.currency(code: Locale.current.currency?.identifier ?? "USD"))
    }

    private var useFirstID: UUID? {
        MerchantGroupingService.useFirst(in: orderedCards)?.id
    }

    var body: some View {
        NavigationStack {
            ScrollView {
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

                    if let hint = hintText {
                        Text(hint)
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }

                    // Full details for whichever card the carousel rests on —
                    // no extra tap needed. `.id` resets per-card view state
                    // (revealed PIN, presented barcode) when swiping cards.
                    if let card = selectedCard {
                        CardDetailContent(card: card)
                            .id(card.id)
                    }

                    Spacer(minLength: 0)
                }
                .padding(.bottom, DesignTokens.Spacing.lg)
            }
            .onAppear {
                // Open on the soonest-to-expire card so its "Use first" badge is
                // visible immediately.
                if let id = useFirstID,
                   let index = orderedCards.firstIndex(where: { $0.id == id }) {
                    selection = index
                }
            }
            .onChange(of: orderedCards.count) { _, count in
                // Last card deleted — nothing left to show.
                if count == 0 {
                    dismiss()
                } else {
                    selection = min(selection, count - 1)
                }
            }
            .frame(maxWidth: .infinity)
            .background(DesignTokens.Color.canvas.ignoresSafeArea())
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") { dismiss() }
                }
                ToolbarItem(placement: .primaryAction) {
                    Menu {
                        Button {
                            showingEdit = true
                        } label: {
                            Label("Edit Card", systemImage: "pencil")
                        }
                        .accessibilityIdentifier("card-edit-button")

                        Button(role: .destructive) {
                            showingDeleteConfirmation = true
                        } label: {
                            Label("Delete Card", systemImage: "trash")
                        }
                        .accessibilityIdentifier("card-delete-button")
                    } label: {
                        Image(systemName: "ellipsis.circle")
                    }
                    .accessibilityIdentifier("card-actions-menu")
                }
            }
            .confirmationDialog("Delete this card?",
                                isPresented: $showingDeleteConfirmation,
                                titleVisibility: .visible) {
                Button("Delete Card", role: .destructive) {
                    if let card = selectedCard {
                        CardDeletion.delete(card, from: context)
                    }
                }
                .accessibilityIdentifier("card-delete-confirm-button")
            } message: {
                Text("This removes the card and its balance history. This can't be undone.")
            }
            .sheet(isPresented: $showingEdit) {
                if let card = selectedCard {
                    CardEditView(card: card)
                }
            }
            .fullScreenCover(item: $tappedBarcode) { barcode in
                BarcodeDisplayView(barcode: barcode)
            }
        }
        .accessibilityIdentifier("merchant-detail-view")
    }

    private var hintText: String? {
        var parts: [String] = []
        if orderedCards.count > 1 {
            parts.append("Swipe to switch cards")
        }
        if selectedCard?.barcodes.isEmpty == false {
            parts.append("Tap to scan at register")
        }
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }

    private func cardPage(card: Card, index: Int) -> some View {
        VStack(spacing: DesignTokens.Spacing.sm) {
            if card.id == useFirstID {
                Text("USE FIRST")
                    .font(.caption2.weight(.bold))
                    .tracking(0.5)
                    .foregroundStyle(DesignTokens.Color.onAccent)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Capsule().fill(DesignTokens.Color.accent))
                    .accessibilityIdentifier("merchant-use-first-badge")
            }
            CardView(card: card, index: index, style: .redemption,
                     onCodeTap: { tappedBarcode = $0 })
                .onTapGesture {
                    if let barcode = card.barcodes.first {
                        tappedBarcode = barcode
                    }
                }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("merchant-card-page-\(index)")
    }
}
