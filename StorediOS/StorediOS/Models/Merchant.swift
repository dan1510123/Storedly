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
}
