import SwiftUI
import UIKit

struct MerchantColorService {

    static func backgroundColor(for merchantName: String) -> Color {
        let key = merchantName.lowercased().trimmingCharacters(in: .whitespaces)
        if let hex = colorHexMap[key] {
            return Color(hex: hex)
        }
        return deterministicColor(for: key)
    }

    /// A top-to-bottom gradient derived from the merchant's base color,
    /// lightening slightly at the top and deepening at the bottom for depth.
    static func gradient(for merchantName: String) -> LinearGradient {
        let base = backgroundColor(for: merchantName)
        return LinearGradient(
            colors: [base.adjustBrightness(by: 0.10), base.adjustBrightness(by: -0.12)],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    @MainActor
    static func textColor(for background: Color) -> Color {
        let ui = UIColor(background)
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0
        ui.getRed(&r, green: &g, blue: &b, alpha: nil)
        let L = 0.2126 * lin(Double(r)) + 0.7152 * lin(Double(g)) + 0.0722 * lin(Double(b))
        let vsWhite = (1.05) / (L + 0.05)
        let vsBlack = (L + 0.05) / 0.05
        return vsWhite >= vsBlack ? .white : Color(red: 0.1, green: 0.1, blue: 0.1)
    }

    private static func lin(_ c: Double) -> Double {
        c <= 0.04045 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4)
    }

    private static func deterministicColor(for key: String) -> Color {
        var hash = 0
        for scalar in key.unicodeScalars {
            hash = (hash &* 31) &+ Int(scalar.value)
        }
        let hue = Double(abs(hash) % 360) / 360.0
        return Color(hue: hue, saturation: 0.7, brightness: 0.65)
    }

    private static let colorHexMap: [String: String] = {
        guard let url = Bundle.main.url(forResource: "merchants", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let entries = try? JSONDecoder().decode([[String: String]].self, from: data) else {
            return [:]
        }
        var map: [String: String] = [:]
        for entry in entries {
            if let name = entry["name"], let color = entry["color"] {
                map[name] = color
            }
        }
        return map
    }()
}

extension Color {
    /// Lighten (positive) or darken (negative) a color by adjusting its HSB brightness.
    func adjustBrightness(by amount: Double) -> Color {
        let ui = UIColor(self)
        var h: CGFloat = 0, s: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        guard ui.getHue(&h, saturation: &s, brightness: &b, alpha: &a) else { return self }
        let newB = min(max(b + CGFloat(amount), 0), 1)
        return Color(hue: Double(h), saturation: Double(s), brightness: Double(newB), opacity: Double(a))
    }

    init(hex: String) {
        let trimmed = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var value: UInt64 = 0
        Scanner(string: trimmed).scanHexInt64(&value)
        self.init(
            red: Double((value >> 16) & 0xFF) / 255,
            green: Double((value >> 8) & 0xFF) / 255,
            blue: Double(value & 0xFF) / 255
        )
    }
}
