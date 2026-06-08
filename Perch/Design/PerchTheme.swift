import SwiftUI

struct PerchTheme: Sendable {
    let panel: Color
    let panelBorder: Color
    let panelHighlight: Color
    let card: Color
    let cardBorder: Color
    let tile: Color
    let field: Color
    let text: Color
    let textSecondary: Color
    let textTertiary: Color
    let separator: Color
    let dashedGhost: Color

    static let dark = PerchTheme(
        panel:          Color(hex: 0x242426, opacity: 0.62),
        panelBorder:    Color.white.opacity(0.08),
        panelHighlight: Color.white.opacity(0.06),
        card:           Color(hex: 0x767680, opacity: 0.24),
        cardBorder:     Color.white.opacity(0.04),
        tile:           Color(hex: 0x767680, opacity: 0.36),
        field:          Color(hex: 0x767680, opacity: 0.24),
        text:           Color.white.opacity(0.96),
        textSecondary:  Color(hex: 0xEBEBF5, opacity: 0.6),
        textTertiary:   Color(hex: 0xEBEBF5, opacity: 0.3),
        separator:      Color.white.opacity(0.08),
        dashedGhost:    Color.white.opacity(0.22)
    )

    static let light = PerchTheme(
        panel:          Color(hex: 0xF6F6F6, opacity: 0.72),
        panelBorder:    Color.black.opacity(0.08),
        panelHighlight: Color.white.opacity(0.5),
        card:           Color.white.opacity(0.58),
        cardBorder:     Color.black.opacity(0.04),
        tile:           Color(hex: 0x787880, opacity: 0.18),
        field:          Color(hex: 0x787880, opacity: 0.16),
        text:           Color.black.opacity(0.88),
        textSecondary:  Color(hex: 0x3C3C43, opacity: 0.6),
        textTertiary:   Color(hex: 0x3C3C43, opacity: 0.3),
        separator:      Color.black.opacity(0.08),
        dashedGhost:    Color.black.opacity(0.22)
    )
}

struct PerchThemeKey: EnvironmentKey {
    static let defaultValue: PerchTheme = .dark
}

struct PerchAccentKey: EnvironmentKey {
    static let defaultValue: Accent = .blue
}

extension EnvironmentValues {
    var perchTheme: PerchTheme {
        get { self[PerchThemeKey.self] }
        set { self[PerchThemeKey.self] = newValue }
    }

    var perchAccent: Accent {
        get { self[PerchAccentKey.self] }
        set { self[PerchAccentKey.self] = newValue }
    }
}

extension View {
    func perchTheme(_ theme: PerchTheme) -> some View {
        environment(\.perchTheme, theme)
    }

    func perchAccent(_ accent: Accent) -> some View {
        environment(\.perchAccent, accent)
    }
}

extension PerchTheme {
    var controlFill: Color { card }
    var controlFillStrong: Color { tile }
    var rowFill: Color { card.opacity(0.75) }
    var rowFillSelected: Color { tile }
    var subtleStroke: Color { panelBorder }
}
