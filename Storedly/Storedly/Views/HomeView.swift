import SwiftUI
import SwiftData
import UIKit

struct HomeView: View {
    @Query(sort: \Card.addedAt) private var cards: [Card]
    @State private var displayedTotal: Double = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var lock = VaultLockController()
    @State private var activeSheet: HomeSheet?
    @State private var didPresentMockScan = false
    @State private var searchText = ""

    private enum HomeSheet: Identifiable {
        case scanTypePicker
        case scanner(ScanMode)
        case review(ScanResult)
        case cardDetail(Card)
        case merchant(Merchant)
        var id: String {
            switch self {
            case .scanTypePicker:    return "scanTypePicker"
            case .scanner:           return "scanner"
            case .review:            return "review"
            case .cardDetail:        return "cardDetail"
            case .merchant:          return "merchant"
            }
        }
    }

    private var actualTotal: Double {
        cards.reduce(0) { $0 + $1.cachedBalance }
    }

    /// Cards matching the current search (case- and diacritic-insensitive merchant match).
    private var filteredCards: [Card] {
        let query = searchText.trimmingCharacters(in: .whitespaces)
        guard !query.isEmpty else { return cards }
        return cards.filter {
            ($0.merchant?.displayName ?? "").localizedStandardContains(query)
        }
    }

    /// One stack entry per merchant (cards without a merchant stand alone),
    /// ordered by when the merchant's first card was added.
    private var cardGroups: [MerchantCardGroup] {
        var order: [UUID] = []
        var buckets: [UUID: [Card]] = [:]
        for card in filteredCards {
            let key = card.merchant?.id ?? card.id
            if buckets[key] == nil { order.append(key) }
            buckets[key, default: []].append(card)
        }
        return order.compactMap { buckets[$0].map(MerchantCardGroup.init) }
    }

    private var searchEmptyState: some View {
        VStack(spacing: DesignTokens.Spacing.sm) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 40))
                .foregroundStyle(.secondary)
            Text("No cards match “\(searchText)”")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity, minHeight: 320)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("vault-search-empty")
    }

    @ViewBuilder
    private var vaultContent: some View {
        VStack(spacing: DesignTokens.Spacing.lg) {
            if cards.isEmpty {
                EmptyVaultView(onScan: { presentImport() })
                    .frame(minHeight: 440)
            } else {
                vaultHeader
                if searchText.trimmingCharacters(in: .whitespaces).isEmpty {
                    ExpiringSoonSection(cards: ExpiryService.expiringSoon(cards)) { card in
                        activeSheet = .cardDetail(card)
                    }
                    .padding(.horizontal, DesignTokens.Layout.screenPadding)
                }
                if filteredCards.isEmpty {
                    searchEmptyState
                } else {
                    CardStackView(groups: cardGroups) { group in
                        if group.cards.count > 1, let merchant = group.merchant {
                            activeSheet = .merchant(merchant)
                        } else {
                            activeSheet = .cardDetail(group.cards[0])
                        }
                    }
                    .padding(.horizontal, DesignTokens.Layout.screenPadding)
                }
            }
        }
    }

    var body: some View {
        ZStack {
            // Only render the vault when unlocked, so card data is absent from the
            // accessibility tree (and screen) while the lock screen is shown.
            if lock.isLocked {
                VaultLockView(lock: lock)
            } else {
                mainNavigation
            }

            // Privacy cover so balances never appear in the app-switcher snapshot.
            if scenePhase != .active && !lock.isLocked {
                privacyCover
            }
        }
        .onChange(of: scenePhase) { _, phase in
            lock.handleScenePhase(phase)
        }
    }

    private var mainNavigation: some View {
        NavigationStack {
            ScrollView {
                vaultContent
                    .padding(.top, DesignTokens.Spacing.sm)
                    .padding(.bottom, DesignTokens.Spacing.xl)
            }
            .background(DesignTokens.Color.canvas.ignoresSafeArea())
            .navigationTitle("Storedly")
            .navigationBarTitleDisplayMode(.large)
            .searchable(text: $searchText, prompt: "Search merchants")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        presentImport()
                    } label: {
                        Image(systemName: "plus")
                            .font(.body.weight(.semibold))
                    }
                    .accessibilityIdentifier("import-camera-button")
                }
            }
            .sheet(item: $activeSheet) { sheet in
                switch sheet {
                case .scanTypePicker:
                    ScanTypePickerView(
                        onSelect: { mode in
                            activeSheet = .scanner(mode)
                        },
                        onManualEntry: {
                            activeSheet = .review(ScanResult())
                        }
                    )
                    .presentationDetents([.medium])
                case .scanner(let mode):
                    CardScannerView(
                        scanMode: mode,
                        onScanResult: { result in
                            activeSheet = .review(result)
                        },
                        onManualEntry: {
                            activeSheet = .review(ScanResult())
                        }
                    )
                case .review(let result):
                    CardReviewView(result: result)
                case .cardDetail(let card):
                    CardDetailView(card: card)
                case .merchant(let merchant):
                    MerchantDetailView(merchant: merchant)
                }
            }
        }
        .onAppear {
            animateTotal()
            WidgetDataWriter.update(total: actualTotal, count: cards.count)
            if !didPresentMockScan && CommandLine.arguments.contains("UI_TESTING_MOCK_SCAN") {
                didPresentMockScan = true
                activeSheet = .review(mockScanResult)
            }
        }
        // Re-animate and refresh the widget whenever the underlying total changes
        // (e.g. cards finish loading after launch, or a card is added/removed).
        .onChange(of: actualTotal) {
            animateTotal()
            WidgetDataWriter.update(total: actualTotal, count: cards.count)
        }
    }

    private var privacyCover: some View {
        ZStack {
            DesignTokens.Color.canvas.ignoresSafeArea()
            Image(systemName: "lock.shield")
                .font(.system(size: 44))
                .foregroundStyle(.secondary)
        }
        .accessibilityIdentifier("vault-privacy-cover")
    }

    private func presentImport() {
        if CommandLine.arguments.contains("UI_TESTING_MOCK_SCAN") {
            activeSheet = .review(mockScanResult)
        } else {
            activeSheet = .scanTypePicker
        }
    }

    private var vaultHeader: some View {
        VStack(spacing: DesignTokens.Spacing.xs) {
            Text("TOTAL VALUE")
                .font(DesignTokens.Typography.eyebrow)
                .tracking(1.2)
                .foregroundStyle(.secondary)

            Text(displayedTotal, format: .currency(code: Locale.current.currency?.identifier ?? "USD"))
                .font(DesignTokens.Typography.money(52))
                .contentTransition(.numericText())
                .foregroundStyle(
                    LinearGradient(
                        colors: [DesignTokens.Color.accent.adjustBrightness(by: 0.12),
                                 DesignTokens.Color.accent.adjustBrightness(by: -0.06)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .accessibilityIdentifier("vault-hero-total")

            summaryPill
        }
        .frame(maxWidth: .infinity)
        .padding(.top, DesignTokens.Spacing.sm)
    }

    /// Cards and merchants at a glance, so the hero number has some context
    /// beyond a bare count.
    private var summaryPill: some View {
        let cardLabel = cards.count == 1 ? "1 card" : "\(cards.count) cards"
        let merchantCount = Set(cards.map { $0.merchant?.id ?? $0.id }).count
        let merchantLabel = merchantCount == 1 ? "1 merchant" : "\(merchantCount) merchants"

        return Text("\(cardLabel) · \(merchantLabel)")
            .font(.subheadline.weight(.medium))
            .foregroundStyle(DesignTokens.Color.accent)
            .padding(.horizontal, 14)
            .padding(.vertical, 6)
            .background(Capsule().fill(DesignTokens.Color.accentSoft))
            .accessibilityIdentifier("vault-summary-pill")
    }

    private func animateTotal() {
        if reduceMotion {
            displayedTotal = actualTotal
        } else {
            withAnimation(.easeOut(duration: 1.5)) {
                displayedTotal = actualTotal
            }
        }
    }

    private var mockScanResult: ScanResult {
        ScanResult(
            merchantName: "Starbucks",
            rawCardNumber: "4111111111111111",
            balance: 45.00,
            expirationDate: Calendar.current.date(from: DateComponents(year: 2026, month: 12)),
            barcodes: [(.code128, "SBX-045-2024")],
            capturedImageData: Self.mockCardPhoto()
        )
    }

    /// Placeholder "captured card" JPEG so the mock-scan flow exercises the
    /// review screen's photo section and the saved backup photo end to end.
    private static func mockCardPhoto() -> Data? {
        let size = CGSize(width: 856, height: 540)
        let image = UIGraphicsImageRenderer(size: size).image { ctx in
            UIColor(red: 11/255, green: 110/255, blue: 79/255, alpha: 1).setFill()
            ctx.fill(CGRect(origin: .zero, size: size))
            let attrs: [NSAttributedString.Key: Any] = [
                .font: UIFont.boldSystemFont(ofSize: 64),
                .foregroundColor: UIColor.white
            ]
            ("MOCK CARD PHOTO" as NSString).draw(
                at: CGPoint(x: 120, y: size.height / 2 - 32), withAttributes: attrs)
        }
        return image.jpegData(compressionQuality: 0.8)
    }
}

#Preview {
    HomeView()
        .modelContainer(for: [Card.self, Merchant.self, Barcode.self,
                               ImageAsset.self, Reminder.self, BalanceEvent.self],
                        inMemory: true)
}
