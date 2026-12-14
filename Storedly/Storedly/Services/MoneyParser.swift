import Foundation

/// Parses user-typed money amounts ("45", "$45.00", "45,00", "1,250.50",
/// "1.250,50") into a value rounded to cents. Returns `nil` for anything that
/// isn't clearly an amount, so callers can show an error instead of silently
/// saving $0.
enum MoneyParser {
    static func parse(_ text: String, locale: Locale = .current) -> Double? {
        var s = text.trimmingCharacters(in: .whitespacesAndNewlines)

        // Drop currency markers: the locale's symbol/code (e.g. "US$", "CA$",
        // "USD") first, then any lone currency symbol such as "$", "€", "£".
        for marker in [locale.currencySymbol, locale.currency?.identifier].compactMap({ $0 })
        where !marker.isEmpty {
            s = s.replacingOccurrences(of: marker, with: "")
        }
        s = String(s.unicodeScalars.filter {
            !CharacterSet.whitespaces.contains($0) && $0.properties.generalCategory != .currencySymbol
        }.map(Character.init))

        guard !s.isEmpty,
              s.allSatisfy({ $0.isASCII && ($0.isNumber || $0 == "." || $0 == ",") }),
              s.contains(where: \.isNumber) else { return nil }

        guard let decimalSeparator = decimalSeparator(in: s, locale: locale) else {
            guard isValidGrouping(Substring(s)) else { return nil }
            return Double(s.filter(\.isNumber)).map(roundToCents)
        }

        // Everything before the decimal separator is grouping; after it, only
        // digits are allowed.
        guard let splitIndex = s.lastIndex(of: decimalSeparator),
              isValidGrouping(s[..<splitIndex]) else { return nil }
        let integerPart = s[..<splitIndex].filter(\.isNumber)
        let fractionPart = s[s.index(after: splitIndex)...]
        guard fractionPart.allSatisfy(\.isNumber),
              fractionPart.count <= 2,
              !(integerPart.isEmpty && fractionPart.isEmpty) else { return nil }

        let normalized = (integerPart.isEmpty ? "0" : integerPart) + "." + fractionPart
        return Double(normalized).map(roundToCents)
    }

    /// Decides which separator (if any) marks the decimal point.
    /// - Both "." and "," present → whichever comes last ("1,250.50" / "1.250,50").
    /// - One kind present → decimal if it's the locale's decimal separator, or if
    ///   it appears once with 1–2 digits after it ("45,00" in a US locale).
    ///   Otherwise it's grouping ("1,000").
    private static func decimalSeparator(in s: String, locale: Locale) -> Character? {
        let lastDot = s.lastIndex(of: ".")
        let lastComma = s.lastIndex(of: ",")

        if let lastDot, let lastComma {
            return lastDot > lastComma ? "." : ","
        }
        guard let separator: Character = lastDot != nil ? "." : (lastComma != nil ? "," : nil) else {
            return nil
        }

        let occurrences = s.filter { $0 == separator }.count
        let digitsAfter = s[s.index(after: s.lastIndex(of: separator)!)...].count

        if String(separator) == (locale.decimalSeparator ?? ".") {
            return occurrences == 1 ? separator : nil
        }
        return occurrences == 1 && (1...2).contains(digitsAfter) ? separator : nil
    }

    /// Grouped digits must look like "1,000,000": every group after the first
    /// has exactly three digits. Rejects things like "1.2.3".
    private static func isValidGrouping(_ part: Substring) -> Bool {
        let groups: [Substring] = part.split(omittingEmptySubsequences: false) { (c: Character) -> Bool in
            c == "." || c == ","
        }
        guard groups.count > 1 else { return true }
        let rest: ArraySlice<Substring> = groups.dropFirst()
        return !groups[0].isEmpty && rest.allSatisfy { (g: Substring) -> Bool in g.count == 3 }
    }

    private static func roundToCents(_ value: Double) -> Double {
        (value * 100).rounded() / 100
    }

    /// Plain "45.00"-style text for pre-filling an amount field.
    static func editingText(for value: Double) -> String {
        String(format: "%.2f", value)
    }
}
