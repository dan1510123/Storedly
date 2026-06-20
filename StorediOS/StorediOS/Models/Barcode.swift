import Foundation
import SwiftData

@Model
final class Barcode {
    var id: UUID = UUID()
    var symbology: String = "qr"
    var value: String = ""

    var card: Card?

    init(symbology: String, value: String, card: Card? = nil) {
        self.id = UUID()
        self.symbology = symbology
        self.value = value
        self.card = card
    }

    enum Symbology: String, CaseIterable {
        case code128, code39, qr, pdf417, aztec
        case code93, dataMatrix, ean8, ean13, gs1DataBar, itf14, microPDF417, microQR, upce, unknown
    }
}
