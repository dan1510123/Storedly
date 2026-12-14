import SwiftUI
import SwiftData
import UIKit

struct CardReviewView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    @State private var merchantName: String
    @State private var rawCardNumber: String
    @State private var rawPIN: String
    @State private var balanceText: String
    @State private var expirationDate: Date?
    @State private var barcodes: [(symbology: Barcode.Symbology, value: String)]
    private let capturedImageData: Data?

    init(result: ScanResult = ScanResult()) {
        _merchantName = State(initialValue: result.merchantName)
        _rawCardNumber = State(initialValue: result.rawCardNumber)
        _rawPIN = State(initialValue: "")
        _balanceText = State(initialValue: result.balance.map { String(format: "%.2f", $0) } ?? "")
        _expirationDate = State(initialValue: result.expirationDate)
        _barcodes = State(initialValue: result.barcodes)
        capturedImageData = result.capturedImageData
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Merchant Name", text: $merchantName)
                        .accessibilityIdentifier("review-merchant-field")

                    TextField("Code / ID / Card Number", text: $rawCardNumber)
                        .keyboardType(.asciiCapable)
                        .accessibilityIdentifier("review-card-number-field")

                    SecureField("PIN (optional)", text: $rawPIN)
                        .keyboardType(.numberPad)
                        .accessibilityIdentifier("review-pin-field")

                    if let date = expirationDate {
                        HStack {
                            DatePicker("Expiry", selection: Binding(
                                get: { date },
                                set: { expirationDate = $0 }
                            ), displayedComponents: .date)
                            .accessibilityIdentifier("review-expiry-field")

                            Button {
                                expirationDate = nil
                            } label: {
                                Image(systemName: "xmark.circle.fill")
                                    .foregroundStyle(.secondary)
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("Clear expiry date")
                        }
                    } else {
                        Button("Add Expiry Date (optional)") {
                            expirationDate = Date()
                        }
                        .foregroundStyle(.secondary)
                        .accessibilityIdentifier("review-add-expiry-button")
                    }

                    TextField("Balance (e.g. 45.00)", text: $balanceText)
                        .keyboardType(.decimalPad)
                        .accessibilityIdentifier("review-balance-field")
                } header: {
                    Text("Card Details")
                } footer: {
                    if trimmedMerchantName.isEmpty {
                        Text("Merchant name is required.")
                            .foregroundStyle(.red)
                            .accessibilityIdentifier("review-merchant-required-hint")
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

                if let photo = capturedPhoto {
                    Section {
                        HStack {
                            Spacer()
                            Image(uiImage: photo)
                                .resizable()
                                .scaledToFit()
                                .frame(maxHeight: 180)
                                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                            Spacer()
                        }
                        .listRowBackground(Color.clear)
                        .accessibilityIdentifier("review-card-photo")
                    } header: {
                        Text("Card Photo")
                    } footer: {
                        Text("Saved with the card as a backup you can show at the register.")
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
                        .disabled(trimmedMerchantName.isEmpty)
                        .accessibilityIdentifier("review-save-button")
                }
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("card-review-view")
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

    // MARK: - Captured photo

    private var capturedPhoto: UIImage? {
        capturedImageData.flatMap { UIImage(data: $0) }
    }

    // MARK: - Save

    private var trimmedMerchantName: String {
        merchantName.trimmingCharacters(in: .whitespaces)
    }

    private func save() {
        // Defensive: the Save button is disabled when the name is empty, but a
        // card must never be created without a merchant.
        let normalizedName = Merchant.normalizeDisplayName(merchantName)
        guard !normalizedName.isEmpty else { return }

        let merchant = findOrCreateMerchant(named: normalizedName)

        let card = Card(addedAt: .now, merchant: merchant)
        card.expirationDate = expirationDate

        if !rawCardNumber.isEmpty,
           let encrypted = try? EncryptionService.encrypt(rawCardNumber) {
            card.encryptedCardNumber = encrypted
        }

        if !rawPIN.isEmpty,
           let encrypted = try? EncryptionService.encrypt(rawPIN) {
            card.encryptedPIN = encrypted
        }

        context.insert(card)
        merchant.cards.append(card)

        for b in barcodes {
            let barcode = Barcode(symbology: b.symbology.rawValue, value: b.value, card: card)
            context.insert(barcode)
            card.barcodes.append(barcode)
        }

        // Keep the scan-time photo as a last-resort backup of the physical card.
        if let imageData = capturedImageData {
            let asset = ImageAsset(data: imageData, card: card)
            context.insert(asset)
            card.imageAssets.append(asset)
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
