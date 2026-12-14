import Foundation
import VisionKit
import Vision
import UIKit

struct OCRExtractionService {

    // MARK: - Public

    @available(iOS 16.0, *)
    static func extract(from items: [RecognizedItem]) -> ScanResult {
        var texts: [String] = []
        var rawBarcodes: [(VNBarcodeSymbology, String)] = []

        for item in items {
            switch item {
            case .text(let t):
                texts.append(t.transcript)
            case .barcode(let b):
                if let payload = b.observation.payloadStringValue {
                    rawBarcodes.append((b.observation.symbology, payload))
                }
            @unknown default:
                break
            }
        }

        let barcodes = rawBarcodes.map { (symbology(from: $0.0), $0.1) }
        return extractFromStrings(texts, barcodes: barcodes)
    }

    static func extract(from image: UIImage, completion: @escaping (ScanResult) -> Void) {
        var targetCGImage = image.cgImage
        if targetCGImage == nil, let ciImage = image.ciImage {
            let context = CIContext()
            targetCGImage = context.createCGImage(ciImage, from: ciImage.extent)
        }

        guard let cgImage = targetCGImage else {
            completion(ScanResult())
            return
        }

        let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
        let textRequest = VNRecognizeTextRequest()
        textRequest.recognitionLevel = .accurate
        let barcodeRequest = VNDetectBarcodesRequest()

        DispatchQueue.global(qos: .userInitiated).async {
            var texts: [String] = []
            var barcodes: [(Barcode.Symbology, String)] = []

            do {
                try handler.perform([textRequest])
                if let observations = textRequest.results {
                    for observation in observations {
                        if let topCandidate = observation.topCandidates(1).first {
                            texts.append(topCandidate.string)
                        }
                    }
                }
            } catch {
                // Fail gracefully, keep texts empty
            }

            do {
                try handler.perform([barcodeRequest])
                if let observations = barcodeRequest.results {
                    for observation in observations {
                        if let payload = observation.payloadStringValue {
                            let symb = symbology(from: observation.symbology)
                            barcodes.append((symb, payload))
                        }
                    }
                }
            } catch {
                // Fail gracefully, keep barcodes empty
            }

            let result = extractFromStrings(texts, barcodes: barcodes)
            DispatchQueue.main.async {
                completion(result)
            }
        }
    }

    // MARK: - Testable core (used directly by unit tests)

    static func extractFromStrings(
        _ texts: [String],
        barcodes: [(symbology: Barcode.Symbology, value: String)] = []
    ) -> ScanResult {
        var result = ScanResult()
        result.barcodes = barcodes

        var used = Set<String>()

        if let number = parseCardNumber(from: texts) {
            result.rawCardNumber = number
            used.insert(number)
        }
        if let bal = parseBalance(from: texts) {
            result.balance = bal
        }
        if let exp = parseExpiry(from: texts) {
            result.expirationDate = exp
        }

        result.merchantName = parseMerchant(from: texts, excluding: used)
        return result
    }

    // MARK: - Field parsers

    static func parseCardNumber(from texts: [String]) -> String? {
        let pattern = /\b(\d{4}[\s\-]?\d{4}[\s\-]?\d{4}[\s\-]?\d{1,7})\b/
        for text in texts {
            if let match = text.firstMatch(of: pattern) {
                let digits = String(match.1).filter(\.isNumber)
                if digits.count >= 12 && digits.count <= 19 {
                    return digits
                }
            }
        }
        return nil
    }

    static func parseBalance(from texts: [String]) -> Double? {
        let pattern = /\$\s*(\d+(?:\.\d{1,2})?)/
        for text in texts {
            if let match = text.firstMatch(of: pattern) {
                return Double(String(match.1))
            }
        }
        return nil
    }

    static func parseExpiry(from texts: [String]) -> Date? {
        let pattern = /\b(0[1-9]|1[0-2])\/(20\d{2}|\d{2})\b/
        for text in texts {
            if let match = text.firstMatch(of: pattern) {
                let monthStr = String(match.1)
                let yearStr = String(match.2)
                guard let month = Int(monthStr) else { continue }
                let year = yearStr.count == 2 ? 2000 + (Int(yearStr) ?? 0) : (Int(yearStr) ?? 0)
                var comps = DateComponents()
                comps.month = month
                comps.year = year
                comps.day = 1
                return Calendar.current.date(from: comps)
            }
        }
        return nil
    }

    static func parseMerchant(from texts: [String], excluding used: Set<String>) -> String {
        let cardPattern = /\b\d{4}[\s\-]?\d{4}[\s\-]?\d{4}[\s\-]?\d{1,7}\b/
        let balancePattern = /\$\s*\d+(?:\.\d{1,2})?/
        let expiryPattern = /\b(0[1-9]|1[0-2])\/(20\d{2}|\d{2})\b/
        let numberOnlyPattern = /^\s*[\d\s\-\$\/\.]+\s*$/

        var best = ""
        for text in texts {
            let trimmed = text.trimmingCharacters(in: .whitespaces)
            guard trimmed.count > 3 else { continue }
            guard !used.contains(trimmed.filter(\.isNumber)) else { continue }
            guard trimmed.firstMatch(of: cardPattern) == nil else { continue }
            guard trimmed.firstMatch(of: balancePattern) == nil else { continue }
            guard trimmed.firstMatch(of: expiryPattern) == nil else { continue }
            guard trimmed.firstMatch(of: numberOnlyPattern) == nil else { continue }
            if trimmed.count > best.count {
                best = trimmed
            }
        }
        return best
    }

    // MARK: - Symbology mapping

    static func symbology(from vn: VNBarcodeSymbology) -> Barcode.Symbology {
        switch vn {
        case .qr:          return .qr
        case .code128:     return .code128
        case .code39:      return .code39
        case .pdf417:      return .pdf417
        case .aztec:       return .aztec
        case .code93:      return .code93
        case .dataMatrix:  return .dataMatrix
        case .ean8:        return .ean8
        case .ean13:       return .ean13
        case .upce:        return .upce
        case .itf14:       return .itf14
        case .microPDF417: return .microPDF417
        case .microQR:     return .microQR
        default:           return .unknown
        }
    }
}
