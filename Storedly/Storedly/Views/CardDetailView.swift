import SwiftUI
import SwiftData
import UIKit

struct CardDetailView: View {
    let card: Card
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @State private var showingEdit = false
    @State private var showingDeleteConfirmation = false
    @State private var tappedBarcode: Barcode?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: DesignTokens.Spacing.lg) {
                    CardView(card: card, index: 0, style: .redemption,
                             onCodeTap: { tappedBarcode = $0 })
                        .padding(.top, DesignTokens.Spacing.md)
                        .onTapGesture {
                            if let barcode = card.barcodes.first {
                                tappedBarcode = barcode
                            }
                        }

                    CardDetailContent(card: card)

                    Spacer(minLength: 0)
                }
                .padding(.bottom, DesignTokens.Spacing.lg)
            }
            .background(DesignTokens.Color.canvas.ignoresSafeArea())
            .navigationTitle(card.merchant?.displayName ?? "Gift Card")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") { dismiss() }
                }
                ToolbarItem(placement: .primaryAction) {
                    Menu {
                        Button {
                            showingEdit = true
                        } label: {
                            Label("Edit Card", systemImage: "pencil")
                        }
                        .accessibilityIdentifier("card-edit-button")

                        Button(role: .destructive) {
                            showingDeleteConfirmation = true
                        } label: {
                            Label("Delete Card", systemImage: "trash")
                        }
                        .accessibilityIdentifier("card-delete-button")
                    } label: {
                        Image(systemName: "ellipsis.circle")
                    }
                    .accessibilityIdentifier("card-actions-menu")
                }
            }
            .confirmationDialog("Delete this card?",
                                isPresented: $showingDeleteConfirmation,
                                titleVisibility: .visible) {
                Button("Delete Card", role: .destructive) {
                    CardDeletion.delete(card, from: context)
                    dismiss()
                }
                .accessibilityIdentifier("card-delete-confirm-button")
            } message: {
                Text("This removes the card and its balance history. This can't be undone.")
            }
            .sheet(isPresented: $showingEdit) {
                CardEditView(card: card)
            }
            .fullScreenCover(item: $tappedBarcode) { barcode in
                BarcodeDisplayView(barcode: barcode)
            }
        }
    }
}
