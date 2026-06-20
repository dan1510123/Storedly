import SwiftUI
import UIKit

struct BarcodeDisplayView: View {
    let barcode: Barcode
    @Environment(\.dismiss) private var dismiss
    @State private var savedBrightness: CGFloat = UIScreen.main.brightness

    var body: some View {
        ZStack {
            Color.white.ignoresSafeArea()

            VStack(spacing: 32) {
                Spacer()

                if let uiImage = BarcodeRenderingService.image(for: barcode, targetWidth: UIScreen.main.bounds.width - 48) {
                    Image(uiImage: uiImage)
                        .resizable()
                        .interpolation(.none)
                        .scaledToFit()
                        .padding(.horizontal, 24)
                        .accessibilityIdentifier("barcode-image")
                } else {
                    Image(systemName: "barcode")
                        .font(.system(size: 80))
                        .foregroundStyle(.secondary)
                        .accessibilityIdentifier("barcode-image")
                }

                VStack(spacing: 8) {
                    Text(barcode.value)
                        .font(.caption.monospaced())
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 24)
                        .accessibilityIdentifier("barcode-value-label")

                    Text(symbologyLabel)
                        .font(.caption2)
                        .foregroundStyle(Color(.tertiaryLabel))
                        .accessibilityIdentifier("barcode-symbology-label")
                }

                Spacer()

                Button("Done") { dismiss() }
                    .buttonStyle(.borderedProminent)
                    .tint(DesignTokens.Color.accent)
                    .padding(.bottom, 48)
                    .accessibilityIdentifier("barcode-done-button")
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("barcode-display-view")
        .onAppear {
            savedBrightness = UIScreen.main.brightness
            UIScreen.main.brightness = 1.0
        }
        .onDisappear {
            UIScreen.main.brightness = savedBrightness
        }
    }

    private var symbologyLabel: String {
        (Barcode.Symbology(rawValue: barcode.symbology) ?? .unknown).displayName
    }
}
