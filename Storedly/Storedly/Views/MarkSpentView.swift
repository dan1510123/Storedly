import SwiftUI
import SwiftData

struct MarkSpentView: View {
    let card: Card
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var amountText = ""

    private var amount: Double? { MoneyParser.parse(amountText) }

    private var isUnparseable: Bool {
        !amountText.trimmingCharacters(in: .whitespaces).isEmpty && amount == nil
    }

    private var isOverBalance: Bool {
        guard let amount else { return false }
        return amount > card.cachedBalance
    }

    private var isValid: Bool {
        guard let amount else { return false }
        return amount > 0 && amount <= card.cachedBalance
    }

    private var balanceText: String {
        card.cachedBalance.formatted(.currency(code: Locale.current.currency?.identifier ?? "USD"))
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    HStack {
                        Text("Amount")
                        Spacer()
                        TextField("0.00", text: $amountText)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                            .accessibilityIdentifier("mark-spent-amount-field")
                    }

                    Button("Used it all") {
                        amountText = MoneyParser.editingText(for: card.cachedBalance)
                    }
                    .tint(DesignTokens.Color.accent)
                    .accessibilityIdentifier("mark-spent-used-all-button")
                } header: {
                    Text("Remaining balance \(balanceText)")
                } footer: {
                    if isUnparseable {
                        Text("Enter an amount like 12.50.")
                            .foregroundStyle(.red)
                            .accessibilityIdentifier("mark-spent-invalid-error")
                    } else if isOverBalance {
                        Text("Amount can't be more than the \(balanceText) balance.")
                            .foregroundStyle(.red)
                            .accessibilityIdentifier("mark-spent-error")
                    }
                }
            }
            .navigationTitle("Mark Amount Spent")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Confirm") { confirm() }
                        .disabled(!isValid)
                        .accessibilityIdentifier("mark-spent-confirm-button")
                }
            }
        }
        .accessibilityIdentifier("mark-spent-view")
    }

    private func confirm() {
        guard let amount else { return }
        if case .success = BalanceService.recordSpend(amount: amount, on: card, context: context) {
            dismiss()
        }
    }
}
