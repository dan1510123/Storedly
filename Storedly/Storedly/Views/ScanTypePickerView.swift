import SwiftUI

struct ScanTypePickerView: View {
    var onSelect: (ScanMode) -> Void
    var onManualEntry: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            Text("What are you scanning?")
                .font(.title2.bold())
                .padding(.top, 32)
                .padding(.bottom, 8)

            Text("Pick based on what you're pointing at.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .padding(.bottom, 32)

            VStack(spacing: 12) {
                ScanTypeRow(
                    icon: "creditcard.viewfinder",
                    title: "Physical Card",
                    subtitle: "Reads text, barcodes, and QR codes off a card face",
                    accessibilityId: "scan-type-card-button",
                    action: { onSelect(.card) }
                )
                ScanTypeRow(
                    icon: "barcode.viewfinder",
                    title: "Barcode or QR Code",
                    subtitle: "Point at a standalone code on a receipt, screen, or label",
                    accessibilityId: "scan-type-code-button",
                    action: { onSelect(.code) }
                )
            }
            .padding(.horizontal, 20)

            Button("Enter Manually") {
                onManualEntry()
            }
            .buttonStyle(.bordered)
            .padding(.top, 28)
            .padding(.bottom, 40)
            .accessibilityIdentifier("scanner-enter-manually-button")
        }
        .frame(maxWidth: .infinity)
    }
}

private struct ScanTypeRow: View {
    let icon: String
    let title: String
    let subtitle: String
    let accessibilityId: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 16) {
                Image(systemName: icon)
                    .font(.system(size: 26))
                    .frame(width: 44, height: 44)
                    .foregroundStyle(DesignTokens.Color.accent)

                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.headline)
                        .foregroundStyle(.primary)
                    Text(subtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
            .background(Color(.secondarySystemBackground))
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(accessibilityId)
    }
}
