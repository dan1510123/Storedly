import Foundation
import WidgetKit

/// Publishes the vault total to a shared App Group container so the
/// total-value widget can render it. Safe no-op until the App Group is
/// configured in Xcode (see StoredlyWidget/README.md).
enum WidgetDataWriter {
    static let appGroup = "group.com.danielluo.Storedly"
    static let totalKey = "vault.totalValue"
    static let countKey = "vault.cardCount"
    static let currencyKey = "vault.currencyCode"

    static func update(total: Double, count: Int) {
        guard let defaults = UserDefaults(suiteName: appGroup) else { return }
        defaults.set(total, forKey: totalKey)
        defaults.set(count, forKey: countKey)
        defaults.set(Locale.current.currency?.identifier ?? "USD", forKey: currencyKey)
        WidgetCenter.shared.reloadAllTimelines()
    }
}
