import SwiftUI

struct EmptyVaultView: View {
    var onScan: () -> Void = {}

    var body: some View {
        VStack(spacing: DesignTokens.Spacing.md) {
            Spacer()

            ZStack {
                Circle()
                    .fill(DesignTokens.Color.accentSoft)
                    .frame(width: 120, height: 120)
                Image(systemName: "creditcard.and.123")
                    .font(.system(size: 52, weight: .regular))
                    .foregroundStyle(DesignTokens.Color.accent)
            }

            VStack(spacing: DesignTokens.Spacing.xs) {
                Text("Your vault is empty")
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(.primary)

                Text("The average household has $187\nin unused gift cards. Scan your first\none to start tracking.")
                    .font(.subheadline)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.secondary)
                    .accessibilityIdentifier("vault-empty-state-label")
            }

            Button(action: onScan) {
                Label("Scan a Card", systemImage: "camera.fill")
                    .font(.headline)
                    .padding(.horizontal, DesignTokens.Spacing.lg)
                    .padding(.vertical, 14)
            }
            .buttonStyle(.borderedProminent)
            .tint(DesignTokens.Color.accent)
            .clipShape(Capsule())
            .padding(.top, DesignTokens.Spacing.xs)
            .accessibilityIdentifier("empty-scan-button")

            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(.horizontal, DesignTokens.Layout.screenPadding)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("vault-empty-state")
    }
}

#Preview {
    EmptyVaultView()
}
