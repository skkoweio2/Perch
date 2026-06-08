import SwiftUI

enum PerchTokens {
    enum Radius {
        static let panel: CGFloat = 20
        static let card: CGFloat = 12
        static let tile: CGFloat = 10
        static let pill: CGFloat = 999
        static let hair: CGFloat = 8
    }

    enum Space {
        static let xs: CGFloat = 4
        static let s: CGFloat = 8
        static let m: CGFloat = 12
        static let l: CGFloat = 16
        static let xl: CGFloat = 20
        static let xxl: CGFloat = 24
        static let xxxl: CGFloat = 32
    }

    struct TextStyle {
        let size: CGFloat
        let weight: Font.Weight
        let tracking: CGFloat
    }

    enum Typography {
        static let title   = TextStyle(size: 13, weight: .semibold, tracking: -0.08)
        static let body    = TextStyle(size: 11, weight: .regular,  tracking:  0)
        static let large   = TextStyle(size: 15, weight: .semibold, tracking: -0.2)
        static let caption = TextStyle(size: 10, weight: .medium,   tracking:  0.04)
    }

    struct Shadow {
        let color: Color
        let radius: CGFloat
        let x: CGFloat
        let y: CGFloat
    }

    enum Shadows {
        static let panel = Shadow(color: .black.opacity(0.25), radius: 15, x: 0, y: 10)
        static let card  = Shadow(color: .black.opacity(0.06), radius: 1.5, x: 0, y: 1)
    }
}

extension Text {
    func perchStyle(_ style: PerchTokens.TextStyle) -> some View {
        self.font(.system(size: style.size, weight: style.weight))
            .tracking(style.tracking)
    }
}

extension View {
    func perchShadow(_ shadow: PerchTokens.Shadow) -> some View {
        self.shadow(color: shadow.color, radius: shadow.radius, x: shadow.x, y: shadow.y)
    }
}
