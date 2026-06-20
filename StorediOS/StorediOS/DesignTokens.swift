import SwiftUI

enum DesignTokens {
    enum Color {
        /// App background — a soft, slightly warm light gray.
        static let canvas = SwiftUI.Color(red: 244/255, green: 244/255, blue: 247/255)
        /// Primary brand green.
        static let accent = SwiftUI.Color(red: 11/255, green: 110/255, blue: 79/255)
        /// Muted accent for secondary surfaces.
        static let accentSoft = SwiftUI.Color(red: 11/255, green: 110/255, blue: 79/255).opacity(0.12)
    }

    enum Layout {
        static let cardRadius: CGFloat = 22
        static let cardPeek: CGFloat = 74
        static let cardHeight: CGFloat = 210
        static let cardWidth: CGFloat = 343
        static let screenPadding: CGFloat = 20
    }

    enum Spacing {
        static let xs: CGFloat = 6
        static let sm: CGFloat = 12
        static let md: CGFloat = 20
        static let lg: CGFloat = 32
        static let xl: CGFloat = 44
    }

    enum Typography {
        static func money(_ size: CGFloat = 34) -> Font {
            .system(size: size, weight: .bold, design: .rounded)
                .monospacedDigit()
        }

        /// Small uppercase caption used for section labels and eyebrow text.
        static let eyebrow: Font = .system(size: 13, weight: .semibold, design: .rounded)
    }

    enum Shadow {
        static let card = SwiftUI.Color.black.opacity(0.18)
        static let soft = SwiftUI.Color.black.opacity(0.08)
    }
}

extension View {
    /// Standard floating-surface shadow used by cards and panels.
    func cardShadow() -> some View {
        shadow(color: DesignTokens.Shadow.card, radius: 14, x: 0, y: 8)
    }
}
