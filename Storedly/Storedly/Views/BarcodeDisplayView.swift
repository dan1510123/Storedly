import SwiftUI
import UIKit

struct BarcodeDisplayView: View {
    let barcode: Barcode
    @Environment(\.dismiss) private var dismiss
    @State private var savedBrightness: CGFloat = UIScreen.main.brightness

    var body: some View {
        ZStack {
            Color.white.ignoresSafeArea()

            VStack(spacing: DesignTokens.Spacing.lg) {
                Spacer()

                if let name = barcode.card?.merchant?.displayName {
                    Text(name)
                        .font(.title2.weight(.bold))
                        .foregroundStyle(.black)
                }

                Text("Show this to the cashier")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)

                VStack(spacing: DesignTokens.Spacing.md) {
                    if let uiImage = BarcodeRenderingService.image(for: barcode, targetWidth: UIScreen.main.bounds.width - 96) {
                        Image(uiImage: uiImage)
                            .resizable()
                            .interpolation(.none)
                            .scaledToFit()
                            .accessibilityIdentifier("barcode-image")
                    } else {
                        Image(systemName: "barcode")
                            .font(.system(size: 80))
                            .foregroundStyle(.secondary)
                            .accessibilityIdentifier("barcode-image")
                    }

                    Text(barcode.value)
                        .font(.callout.monospaced().weight(.medium))
                        .foregroundStyle(.black)
                        .multilineTextAlignment(.center)
                        .accessibilityIdentifier("barcode-value-label")

                    Text(symbologyLabel)
                        .font(.caption2.weight(.medium))
                        .foregroundStyle(.secondary)
                        .accessibilityIdentifier("barcode-symbology-label")
                }
                .padding(DesignTokens.Spacing.lg)
                .background(
                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .fill(Color.white)
                        .shadow(color: .black.opacity(0.12), radius: 18, x: 0, y: 6)
                )
                .padding(.horizontal, DesignTokens.Spacing.md)

                Spacer()

                Button("Done") { dismiss() }
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(DesignTokens.Color.accent)
                    .foregroundStyle(.white)
                    .clipShape(Capsule())
                    .padding(.horizontal, DesignTokens.Spacing.xl)
                    .padding(.bottom, DesignTokens.Spacing.xl)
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
