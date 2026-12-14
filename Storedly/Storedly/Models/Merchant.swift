import Foundation
import SwiftData

@Model
final class Merchant {
    var id: UUID = UUID()
    var name: String = ""
    var displayName: String = ""
    var brandColor: String?

    @Relationship(deleteRule: .nullify) var cards: [Card] = []

    init(displayName: String, brandColor: String? = nil) {
        self.id = UUID()
        self.displayName = displayName
        self.name = displayName.lowercased().trimmingCharacters(in: .whitespaces)
        self.brandColor = brandColor
    }

    /// Canonical display form of a user-entered merchant name: whitespace
    /// trimmed and the first letter of each word capitalized. The rest of each
    /// word is left untouched so names like "IKEA" or "McDonald's" survive.
    static func normalizeDisplayName(_ raw: String) -> String {
        raw.trimmingCharacters(in: .whitespacesAndNewlines)
            .split(separator: " ")
            .map { $0.prefix(1).uppercased() + $0.dropFirst() }
            .joined(separator: " ")
    }
}
