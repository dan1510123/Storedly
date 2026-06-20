import SwiftUI
import SwiftData
import UIKit

struct CardReviewView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query private var cards: [Card]

    @State private var merchantName: String
    @State private var rawCardNumber: String
    @State private var balanceText: String
    @State private var expirationDate: Date?
    @State private var barcodes: [(symbology: Barcode.Symbology, value: String)]
    @State private var isCardNumberFocused = false
    @State private var showLimitBanner = false

    init(result: ScanResult = ScanResult()) {
        _merchantName = State(initialValue: result.merchantName)
        _rawCardNumber = State(initialValue: result.rawCardNumber)
        _balanceText = State(initialValue: result.balance.map { String(format: "%.2f", $0) } ?? "")
        _expirationDate = State(initialValue: result.expirationDate)
        _barcodes = State(initialValue: result.barcodes)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Card Details") {
                    TextField("Merchant Name", text: $merchantName)
                        .accessibilityIdentifier("review-merchant-field")

                    TextField("Card Number", text: displayCardNumber,
                              onEditingChanged: { editing in isCardNumberFocused = editing })
                        .keyboardType(.numberPad)
                        .accessibilityIdentifier("review-card-number-field")

                    TextField("Balance (e.g. 45.00)", text: $balanceText)
                        .keyboardType(.decimalPad)
                        .accessibilityIdentifier("review-balance-field")

                    if let date = expirationDate {
                        DatePicker("Expiry", selection: Binding(
                            get: { date },
                            set: { expirationDate = $0 }
                        ), displayedComponents: .date)
                        .accessibilityIdentifier("review-expiry-field")
                    } else {
                        DatePicker("Expiry (optional)", selection: Binding(
                            get: { Date() },
                            set: { expirationDate = $0 }
                        ), displayedComponents: .date)
                        .accessibilityIdentifier("review-expiry-field")
                    }
                }

                if !barcodes.isEmpty {
                    Section("Detected Barcodes") {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(barcodes.indices, id: \.self) { i in
                                    barcodeChip(barcodes[i], index: i)
                                }
                            }
                        }
                    }
                }

                if showLimitBanner {
                    Section {
                        Label("Free tier limit reached (5 cards). Upgrade to add more.", systemImage: "lock.fill")
                            .foregroundStyle(.orange)
                            .accessibilityIdentifier("review-limit-banner")
                    }
                }
            }
            .navigationTitle("Review Card")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .accessibilityIdentifier("review-cancel-button")
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }
                        .disabled(merchantName.trimmingCharacters(in: .whitespaces).isEmpty)
                        .accessibilityIdentifier("review-save-button")
                }
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("card-review-view")
    }

    // MARK: - Card number masking

    private var displayCardNumber: Binding<String> {
        Binding(
            get: {
                if isCardNumberFocused { return rawCardNumber }
                let digits = rawCardNumber.filter(\.isNumber)
                guard digits.count >= 4 else { return rawCardNumber }
                return "•••• " + String(digits.suffix(4))
            },
            set: { rawCardNumber = $0.filter(\.isNumber) }
        )
    }

    // MARK: - Barcode chip

    private func barcodeChip(_ barcode: (symbology: Barcode.Symbology, value: String), index: Int) -> some View {
        Text(barcode.symbology.displayName)
            .font(.caption.monospaced())
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(Color(.systemGray5))
            .clipShape(Capsule())
            .accessibilityIdentifier("review-barcode-chip-\(index)")
    }

    // MARK: - Save

    private func save() {
        guard cards.count < 5 else {
            showLimitBanner = true
            return
        }

        let normalizedName = merchantName.trimmingCharacters(in: .whitespaces)
        let merchant = findOrCreateMerchant(named: normalizedName)

        let card = Card(addedAt: .now, merchant: merchant)
        card.expirationDate = expirationDate

        if !rawCardNumber.isEmpty,
           let encrypted = try? EncryptionService.encrypt(rawCardNumber) {
            card.encryptedCardNumber = encrypted
        }

        context.insert(card)
        merchant.cards.append(card)

        for b in barcodes {
            let barcode = Barcode(symbology: b.symbology.rawValue, value: b.value, card: card)
            context.insert(barcode)
            card.barcodes.append(barcode)
        }

        if let balanceVal = Double(balanceText), balanceVal > 0 {
            let event = BalanceEvent(amountDelta: balanceVal, note: "Imported balance", card: card)
            context.insert(event)
            card.balanceEvents.append(event)
            card.recomputeBalance()
        }

        try? context.save()

        scheduleExpirationReminderIfNeeded(for: card, merchant: normalizedName)

        dismiss()
    }

    /// Schedules a local expiration reminder for the saved card and persists a
    /// matching `Reminder`. Skipped during UI tests to avoid the system
    /// permission dialog interfering with automation.
    private func scheduleExpirationReminderIfNeeded(for card: Card, merchant: String) {
        let uiTestingArgs = ["UI_TESTING", "UI_TESTING_WITH_CARDS",
                             "UI_TESTING_MOCK_SCAN", "UI_TESTING_CAMERA_DENIED"]
        if uiTestingArgs.contains(where: { CommandLine.arguments.contains($0) }) { return }

        guard let expiration = expirationDate else { return }
        let leadDays = NotificationService.defaultLeadDays
        let fireDate = Calendar.current.date(byAdding: .day, value: -leadDays, to: expiration) ?? expiration

        Task { @MainActor in
            guard let notificationId = await NotificationService.scheduleExpirationReminder(
                merchant: merchant, expiration: expiration
            ) else { return }

            let reminder = Reminder(fireDate: fireDate, notificationId: notificationId, card: card)
            context.insert(reminder)
            card.reminders.append(reminder)
            try? context.save()
        }
    }

    private func findOrCreateMerchant(named displayName: String) -> Merchant {
        let normalized = displayName.lowercased().trimmingCharacters(in: .whitespaces)
        let descriptor = FetchDescriptor<Merchant>(
            predicate: #Predicate { $0.name == normalized }
        )
        if let existing = (try? context.fetch(descriptor))?.first {
            return existing
        }
        let merchant = Merchant(displayName: displayName)
        context.insert(merchant)
        return merchant
    }
}

// MARK: - Symbology display name

extension Barcode.Symbology {
    var displayName: String {
        switch self {
        case .qr:         return "QR"
        case .code128:    return "Code 128"
        case .code39:     return "Code 39"
        case .pdf417:     return "PDF417"
        case .aztec:      return "Aztec"
        case .code93:     return "Code 93"
        case .dataMatrix: return "Data Matrix"
        case .ean8:       return "EAN-8"
        case .ean13:      return "EAN-13"
        case .gs1DataBar: return "GS1 DataBar"
        case .itf14:      return "ITF-14"
        case .microPDF417: return "MicroPDF417"
        case .microQR:    return "Micro QR"
        case .upce:       return "UPC-E"
        case .unknown:    return "Barcode"
        }
    }
}

#Preview {
    CardReviewView(result: ScanResult(
        merchantName: "Starbucks",
        rawCardNumber: "4111111111111111",
        balance: 45.00,
        expirationDate: Calendar.current.date(from: DateComponents(year: 2026, month: 12)),
        barcodes: [(.code128, "SBX-045-2024")]
    ))
    .modelContainer(for: [Card.self, Merchant.self, Barcode.self,
                           ImageAsset.self, Reminder.self, BalanceEvent.self],
                    inMemory: true)
}
