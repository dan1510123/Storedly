import SwiftUI
import SwiftData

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
        case scanner
        case review(ScanResult)
        case cardDetail(Card)
        var id: String {
            switch self {
            case .scanner:       return "scanner"
            case .review:        return "review"
            case .cardDetail:    return "cardDetail"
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
                if filteredCards.isEmpty {
                    searchEmptyState
                } else {
                    CardStackView(cards: filteredCards)
                        .padding(.horizontal, DesignTokens.Layout.screenPadding)
                        .onTapGesture {
                            if let first = filteredCards.first {
                                activeSheet = .cardDetail(first)
                            }
                        }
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
            .navigationTitle("Stored")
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
                case .scanner:
                    CardScannerView(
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
            activeSheet = .scanner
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
                .accessibilityIdentifier("vault-hero-total")

            Text(cards.count == 1 ? "1 card" : "\(cards.count) cards")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, DesignTokens.Spacing.sm)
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
            barcodes: [(.code128, "SBX-045-2024")]
        )
    }
}

#Preview {
    HomeView()
        .modelContainer(for: [Card.self, Merchant.self, Barcode.self,
                               ImageAsset.self, Reminder.self, BalanceEvent.self],
                        inMemory: true)
}
