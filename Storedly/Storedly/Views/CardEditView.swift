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
        _balanceText = State(initialValue: String(format: "%.2f", card.cachedBalance))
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
                        .disabled(trimmedMerchantName.isEmpty)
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

    private func save() {
        let normalizedName = Merchant.normalizeDisplayName(merchantName)
        guard !normalizedName.isEmpty else { return }

        updateMerchantIfNeeded(to: normalizedName)

        card.encryptedCardNumber = rawCardNumber.isEmpty
            ? nil
            : try? EncryptionService.encrypt(rawCardNumber)
        card.encryptedPIN = rawPIN.isEmpty
            ? nil
            : try? EncryptionService.encrypt(rawPIN)

        if card.expirationDate != expirationDate {
            card.expirationDate = expirationDate
            rescheduleExpirationReminder()
        }

        if let newBalance = Double(balanceText) {
            let delta = newBalance - card.cachedBalance
            if abs(delta) >= 0.005 {
                let event = BalanceEvent(amountDelta: delta, note: "Balance corrected", card: card)
                context.insert(event)
                card.balanceEvents.append(event)
                card.recomputeBalance()
            }
        }

        try? context.save()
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

    /// Cancels any pending expiration reminders and schedules a fresh one for
    /// the new date. Skipped during UI tests (system permission dialog).
    private func rescheduleExpirationReminder() {
        let uiTestingArgs = ["UI_TESTING", "UI_TESTING_WITH_CARDS",
                             "UI_TESTING_MOCK_SCAN", "UI_TESTING_CAMERA_DENIED"]
        if uiTestingArgs.contains(where: { CommandLine.arguments.contains($0) }) { return }

        for reminder in card.reminders {
            NotificationService.cancel(identifier: reminder.notificationId)
            context.delete(reminder)
        }
        card.reminders.removeAll()

        guard let expiration = expirationDate else { return }
        let merchant = trimmedMerchantName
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
}
