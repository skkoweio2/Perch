import SwiftUI

enum Accent: String, CaseIterable, Identifiable, Sendable {
    case blue, purple, green, orange, pink, graphite

    var id: String { rawValue }

    var base: Color {
        switch self {
        case .blue:     Color(hex: 0x0A84FF)
        case .purple:   Color(hex: 0xBF5AF2)
        case .green:    Color(hex: 0x30D158)
        case .orange:   Color(hex: 0xFF9F0A)
        case .pink:     Color(hex: 0xFF375F)
        case .graphite: Color(hex: 0x98989D)
        }
    }

    var soft: Color {
        base.opacity(self == .graphite ? 0.20 : 0.18)
    }
}
