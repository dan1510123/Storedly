import SwiftUI

struct EmptyVaultView: View {
    var body: some View {
        VStack(spacing: 24) {
            Spacer()
            Image(systemName: "creditcard.and.123")
                .font(.system(size: 64))
                .foregroundStyle(DesignTokens.Color.accent)
            Text("average household has $187\nin unused gift cards")
                .font(.body)
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
                .accessibilityIdentifier("vault-empty-state-label")
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("vault-empty-state")
    }
}

#Preview {
    EmptyVaultView()
}
