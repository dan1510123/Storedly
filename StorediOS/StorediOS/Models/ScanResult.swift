import Foundation

struct ScanResult {
    var merchantName: String = ""
    var rawCardNumber: String = ""
    var balance: Double? = nil
    var expirationDate: Date? = nil
    var barcodes: [(symbology: Barcode.Symbology, value: String)] = []
}
