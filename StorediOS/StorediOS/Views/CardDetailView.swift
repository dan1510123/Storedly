import SwiftUI

struct CardDetailView: View {
    let card: Card
    @Environment(\.dismiss) private var dismiss
    @State private var selectedBarcode: Barcode?

    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                CardView(card: card, index: 0)
                    .padding(.top, 24)

                if !card.barcodes.isEmpty {
                    Button {
                        selectedBarcode = card.barcodes.first
                    } label: {
                        Label("Scan at Register", systemImage: "barcode.viewfinder")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(DesignTokens.Color.accent)
                            .foregroundStyle(.white)
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                    }
                    .padding(.horizontal)
                    .accessibilityIdentifier("card-show-barcode-button")
                }

                Spacer()
            }
            .navigationTitle(card.merchant?.displayName ?? "Gift Card")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .fullScreenCover(item: $selectedBarcode) { barcode in
                BarcodeDisplayView(barcode: barcode)
            }
        }
    }
}
