import SwiftUI

enum DesignTokens {
    enum Color {
        static let canvas = SwiftUI.Color(red: 242/255, green: 242/255, blue: 247/255)
        static let accent = SwiftUI.Color(red: 11/255, green: 110/255, blue: 79/255)
    }

    enum Layout {
        static let cardRadius: CGFloat = 18
        static let cardPeek: CGFloat = 68
        static let cardHeight: CGFloat = 200
        static let cardWidth: CGFloat = 343
    }

    enum Typography {
        static func money(_ size: CGFloat = 34) -> Font {
            .system(size: size, weight: .semibold, design: .rounded)
                .monospacedDigit()
        }
    }
}
