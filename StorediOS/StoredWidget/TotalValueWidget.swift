import WidgetKit
import SwiftUI

// MARK: - Shared store (App Group)

/// Mirrors the keys written by the app's `WidgetDataWriter`. Both targets must
/// share the same App Group identifier in their entitlements.
private enum SharedVault {
    static let appGroup = "group.com.danielluo.StorediOS"
    static let totalKey = "vault.totalValue"
    static let countKey = "vault.cardCount"
    static let currencyKey = "vault.currencyCode"

    static func snapshot() -> (total: Double, count: Int, currency: String) {
        let defaults = UserDefaults(suiteName: appGroup)
        return (
            defaults?.double(forKey: totalKey) ?? 0,
            defaults?.integer(forKey: countKey) ?? 0,
            defaults?.string(forKey: currencyKey) ?? "USD"
        )
    }
}

private let accentGreen = Color(red: 11/255, green: 110/255, blue: 79/255)

// MARK: - Timeline

struct VaultEntry: TimelineEntry {
    let date: Date
    let total: Double
    let count: Int
    let currency: String
}

struct VaultProvider: TimelineProvider {
    func placeholder(in context: Context) -> VaultEntry {
        VaultEntry(date: .now, total: 187, count: 3, currency: "USD")
    }

    func getSnapshot(in context: Context, completion: @escaping (VaultEntry) -> Void) {
        let snap = SharedVault.snapshot()
        completion(VaultEntry(date: .now, total: snap.total, count: snap.count, currency: snap.currency))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<VaultEntry>) -> Void) {
        let snap = SharedVault.snapshot()
        let entry = VaultEntry(date: .now, total: snap.total, count: snap.count, currency: snap.currency)
        // The app reloads timelines on every change, so a static entry is enough.
        completion(Timeline(entries: [entry], policy: .never))
    }
}

// MARK: - View

struct TotalValueWidgetView: View {
    var entry: VaultEntry

    private var cardsLabel: String {
        entry.count == 1 ? "1 card" : "\(entry.count) cards"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("TOTAL VALUE")
                .font(.system(size: 11, weight: .semibold, design: .rounded))
                .tracking(1.0)
                .foregroundStyle(.secondary)

            Text(entry.total, format: .currency(code: entry.currency))
                .font(.system(size: 30, weight: .bold, design: .rounded))
                .minimumScaleFactor(0.6)
                .lineLimit(1)
                .foregroundStyle(.primary)

            Spacer(minLength: 0)

            HStack(spacing: 4) {
                Image(systemName: "creditcard.fill")
                    .font(.caption2)
                Text(cardsLabel)
                    .font(.caption.weight(.medium))
            }
            .foregroundStyle(accentGreen)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }
}

// MARK: - Widget

struct TotalValueWidget: Widget {
    let kind = "TotalValueWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: VaultProvider()) { entry in
            TotalValueWidgetView(entry: entry)
                .containerBackground(.fill.tertiary, for: .widget)
        }
        .configurationDisplayName("Vault Total")
        .description("Your total gift card balance at a glance.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

#Preview(as: .systemSmall) {
    TotalValueWidget()
} timeline: {
    VaultEntry(date: .now, total: 478.50, count: 5, currency: "USD")
    VaultEntry(date: .now, total: 45, count: 1, currency: "USD")
}
