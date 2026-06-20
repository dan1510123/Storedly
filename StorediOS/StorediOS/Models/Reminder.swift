import Foundation
import SwiftData

@Model
final class Reminder {
    var id: UUID = UUID()
    var fireDate: Date = Date.now
    var notificationId: String = ""

    var card: Card?

    init(fireDate: Date, notificationId: String = "", card: Card? = nil) {
        self.id = UUID()
        self.fireDate = fireDate
        self.notificationId = notificationId
        self.card = card
    }
}
