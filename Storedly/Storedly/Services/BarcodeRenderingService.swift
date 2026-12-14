import UIKit
import CoreImage

struct BarcodeRenderingService {

    static func image(for barcode: Barcode, targetWidth: CGFloat) -> UIImage? {
        let filterName = ciFilterName(for: Barcode.Symbology(rawValue: barcode.symbology) ?? .unknown)
        guard let filter = CIFilter(name: filterName) else { return nil }

        let data = Data(barcode.value.utf8)
        filter.setValue(data, forKey: "inputMessage")

        if filterName == "CIQRCodeGenerator" {
            filter.setValue("M", forKey: "inputCorrectionLevel")
        }

        guard let output = filter.outputImage else { return nil }

        let scaleX = targetWidth / output.extent.width
        let scaled = output.transformed(by: CGAffineTransform(scaleX: scaleX, y: scaleX))

        let context = CIContext()
        guard let cgImage = context.createCGImage(scaled, from: scaled.extent) else { return nil }
        return UIImage(cgImage: cgImage)
    }

    private static func ciFilterName(for symbology: Barcode.Symbology) -> String {
        switch symbology {
        case .qr, .microQR:
            return "CIQRCodeGenerator"
        case .pdf417, .microPDF417:
            return "CIPDF417BarcodeGenerator"
        case .aztec:
            return "CIAztecCodeGenerator"
        case .dataMatrix:
            return "CIDataMatrixCodeGenerator"
        default:
            return "CICode128BarcodeGenerator"
        }
    }
}
