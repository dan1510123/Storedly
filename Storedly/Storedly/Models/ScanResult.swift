import Foundation

struct ScanResult {
    var merchantName: String = ""
    var rawCardNumber: String = ""
    var balance: Double? = nil
    var expirationDate: Date? = nil
    var barcodes: [(symbology: Barcode.Symbology, value: String)] = []
    /// JPEG of the card as captured at scan time (cropped to the on-screen
    /// guide for camera scans, the full picked photo for library imports).
    /// Stored with the card as a last-resort backup of what was printed on it.
    var capturedImageData: Data? = nil
}
