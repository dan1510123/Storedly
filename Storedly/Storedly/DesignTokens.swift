import SwiftUI
import UIKit

enum DesignTokens {
    enum Color {
        /// App background — light warm gray in light mode, system background in dark mode.
        static let canvas = SwiftUI.Color(UIColor { traits in
            traits.userInterfaceStyle == .dark
                ? .systemBackground
                : UIColor(red: 244/255, green: 244/255, blue: 247/255, alpha: 1)
        })

        /// Primary brand green — dark in light mode for contrast on light surfaces,
        /// bright in dark mode so it reads against dark backgrounds.
        static let accent = SwiftUI.Color(UIColor { traits in
            traits.userInterfaceStyle == .dark
                ? UIColor(red: 52/255, green: 199/255, blue: 139/255, alpha: 1)
                : UIColor(red: 11/255, green: 110/255, blue: 79/255, alpha: 1)
        })

        /// Muted accent fill for icon backgrounds and subtle surfaces.
        static let accentSoft = SwiftUI.Color(UIColor { traits in
            traits.userInterfaceStyle == .dark
                ? UIColor(red: 52/255, green: 199/255, blue: 139/255, alpha: 0.15)
                : UIColor(red: 11/255, green: 110/255, blue: 79/255, alpha: 0.12)
        })

        /// Label color for text sitting directly on an accent-colored surface.
        /// Dark mode accent is bright green → needs black text; light mode is dark green → white.
        static let onAccent = SwiftUI.Color(UIColor { traits in
            traits.userInterfaceStyle == .dark ? .black : .white
        })
    }

    enum Layout {
        static let cardRadius: CGFloat = 22
        /// Visible strip of each stacked card. The card's balance sits directly
        /// beneath its merchant name, so this compact peek keeps both pieces of
        /// information readable while letting cards overlap more tightly.
        static let cardPeek: CGFloat = 104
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
