import Foundation
import SwiftData

@Model
final class ImageAsset {
    var id: UUID = UUID()
    @Attribute(.externalStorage) var data: Data = Data()
    var createdAt: Date = Date.now

    var card: Card?

    init(data: Data, card: Card? = nil) {
        self.id = UUID()
        self.data = data
        self.createdAt = .now
        self.card = card
    }
}
