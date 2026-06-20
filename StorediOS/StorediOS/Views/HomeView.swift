import SwiftUI
import SwiftData

struct HomeView: View {
    @Query(sort: \Card.addedAt) private var cards: [Card]
    @State private var displayedTotal: Double = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var activeSheet: HomeSheet?
    @State private var didPresentMockScan = false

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

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 32) {
                    if !cards.isEmpty {
                        heroTotal
                        CardStackView(cards: cards)
                            .padding(.horizontal)
                            .onTapGesture {
                                if let first = cards.first {
                                    activeSheet = .cardDetail(first)
                                }
                            }
                    } else {
                        EmptyVaultView()
                            .frame(minHeight: 400)
                    }
                }
                .padding(.top, 24)
            }
            .background(DesignTokens.Color.canvas.ignoresSafeArea())
            .navigationTitle("Stored")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        if CommandLine.arguments.contains("UI_TESTING_MOCK_SCAN") {
                            activeSheet = .review(mockScanResult)
                        } else {
                            activeSheet = .scanner
                        }
                    } label: {
                        Image(systemName: "plus")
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
            if !didPresentMockScan && CommandLine.arguments.contains("UI_TESTING_MOCK_SCAN") {
                didPresentMockScan = true
                activeSheet = .review(mockScanResult)
            }
        }
    }

    private var heroTotal: some View {
        Text(displayedTotal, format: .currency(code: Locale.current.currency?.identifier ?? "USD"))
            .font(DesignTokens.Typography.money(48))
            .contentTransition(.numericText())
            .accessibilityIdentifier("vault-hero-total")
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
