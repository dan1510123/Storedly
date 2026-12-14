import SwiftUI

struct VaultLockView: View {
    @ObservedObject var lock: VaultLockController

    var body: some View {
        ZStack {
            DesignTokens.Color.canvas.ignoresSafeArea()

            VStack(spacing: DesignTokens.Spacing.md) {
                Image(systemName: "lock.fill")
                    .font(.system(size: 52))
                    .foregroundStyle(DesignTokens.Color.accent)

                VStack(spacing: DesignTokens.Spacing.xs) {
                    Text("Vault Locked")
                        .font(.title2.weight(.bold))
                    Text("Authenticate to view your gift cards.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }

                Button {
                    lock.authenticate()
                } label: {
                    Label("Unlock", systemImage: "faceid")
                        .font(.headline)
                        .padding(.horizontal, DesignTokens.Spacing.lg)
                        .padding(.vertical, 14)
                }
                .buttonStyle(.borderedProminent)
                .tint(DesignTokens.Color.accent)
                .clipShape(Capsule())
                .padding(.top, DesignTokens.Spacing.xs)
                .accessibilityIdentifier("vault-unlock-button")
            }
            .padding(.horizontal, DesignTokens.Layout.screenPadding)
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("vault-lock-view")
        .onAppear { lock.authenticate() }
    }
}
