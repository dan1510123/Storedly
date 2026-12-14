import SwiftUI
import SwiftData

/// Edit an existing card's details. Mirrors the review form, pre-filled from
/// the card. Balance changes are recorded as correction events so the
/// append-only balance history stays intact.
struct CardEditView: View {
    let card: Card
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    @State private var merchantName: String
    @State private var rawCardNumber: String
    @State private var rawPIN: String
    @State private var balanceText: String
    @State private var expirationDate: Date?

    init(card: Card) {
        self.card = card
        _merchantName = State(initialValue: card.merchant?.displayName ?? "")
        _rawCardNumber = State(initialValue: card.fullCardNumber ?? "")
        _rawPIN = State(initialValue: card.pin ?? "")
        _balanceText = State(initialValue: MoneyParser.editingText(for: card.cachedBalance))
        _expirationDate = State(initialValue: card.expirationDate)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Merchant Name", text: $merchantName)
                        .accessibilityIdentifier("edit-merchant-field")

                    TextField("Code / ID / Card Number", text: $rawCardNumber)
                        .keyboardType(.asciiCapable)
                        .accessibilityIdentifier("edit-card-number-field")

                    TextField("PIN (optional)", text: $rawPIN)
                        .keyboardType(.numberPad)
                        .accessibilityIdentifier("edit-pin-field")

                    if let date = expirationDate {
                        HStack {
                            DatePicker("Expiry", selection: Binding(
                                get: { date },
                                set: { expirationDate = $0 }
                            ), displayedComponents: .date)
                            .accessibilityIdentifier("edit-expiry-field")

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
                        .accessibilityIdentifier("edit-add-expiry-button")
                    }

                    TextField("Balance (e.g. 45.00)", text: $balanceText)
                        .keyboardType(.decimalPad)
                        .accessibilityIdentifier("edit-balance-field")
                } header: {
                    Text("Card Details")
                } footer: {
                    if trimmedMerchantName.isEmpty {
                        Text("Merchant name is required.")
                            .foregroundStyle(.red)
                            .accessibilityIdentifier("edit-merchant-required-hint")
                    } else if parsedBalance == nil {
                        Text("Enter the balance as an amount, like 45.00.")
                            .foregroundStyle(.red)
                            .accessibilityIdentifier("edit-balance-invalid-hint")
                    } else {
                        Text("Balance changes are saved to the card's history as a correction.")
                    }
                }
            }
            .navigationTitle("Edit Card")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .accessibilityIdentifier("edit-cancel-button")
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }
                        .disabled(trimmedMerchantName.isEmpty || parsedBalance == nil)
                        .accessibilityIdentifier("edit-save-button")
                }
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("card-edit-view")
    }

    // MARK: - Save

    private var trimmedMerchantName: String {
        merchantName.trimmingCharacters(in: .whitespaces)
    }

    private var parsedBalance: Double? {
        MoneyParser.parse(balanceText)
    }

    private func save() {
        let normalizedName = Merchant.normalizeDisplayName(merchantName)
        let merchantChanged = card.merchant?.displayName != normalizedName
        guard !normalizedName.isEmpty, let newBalance = parsedBalance else { return }

        updateMerchantIfNeeded(to: normalizedName)

        card.encryptedCardNumber = rawCardNumber.isEmpty
            ? nil
            : try? EncryptionService.encrypt(rawCardNumber)
        card.encryptedPIN = rawPIN.isEmpty
            ? nil
            : try? EncryptionService.encrypt(rawPIN)

        let newExpiration = expirationDate.map { ExpiryService.normalized($0) }
        let expirationChanged = card.expirationDate != newExpiration
        card.expirationDate = newExpiration

        let wasUsedUp = card.isUsedUp
        let delta = newBalance - card.cachedBalance
        if abs(delta) >= 0.005 {
            let event = BalanceEvent(amountDelta: delta, note: "Balance corrected", card: card)
            context.insert(event)
            card.balanceEvents.append(event)
            card.recomputeBalance()
        }

        try? context.save()

        // Reminders depend on the date, the merchant name in their text, and
        // whether there's money left on the card.
        if expirationChanged || wasUsedUp != card.isUsedUp || merchantChanged {
            ReminderScheduler.reschedule(for: card, context: context)
        }
        dismiss()
    }

    /// Moves the card to a different (or new) merchant when the name changed.
    /// An emptied old merchant is kept (not deleted): its MerchantDetailView
    /// may still be presented beneath this sheet, and empty merchants never
    /// show in the vault anyway.
    private func updateMerchantIfNeeded(to displayName: String) {
        let normalized = displayName.lowercased()
        guard card.merchant?.name != normalized else { return }

        let oldMerchant = card.merchant

        let descriptor = FetchDescriptor<Merchant>(
            predicate: #Predicate { $0.name == normalized }
        )
        let merchant: Merchant
        if let existing = (try? context.fetch(descriptor))?.first {
            merchant = existing
        } else {
            merchant = Merchant(displayName: displayName)
            context.insert(merchant)
        }

        card.merchant = merchant
        merchant.cards.append(card)
        oldMerchant?.cards.removeAll { $0.id == card.id }
    }
}
