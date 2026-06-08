import SwiftUI

enum PerchBackground: String, CaseIterable, Identifiable, Sendable {
    case midnight
    case graphite
    case ocean
    case forest
    case ember
    case rose
    case pearl
    case mist
    case daylight

    var id: String { rawValue }

    var title: String {
        switch self {
        case .midnight: "午夜"
        case .graphite: "石墨"
        case .ocean: "深海"
        case .forest: "森林"
        case .ember: "暖焰"
        case .rose: "玫瑰"
        case .pearl: "珍珠"
        case .mist: "晨雾"
        case .daylight: "日光"
        }
    }

    var isLight: Bool {
        switch self {
        case .pearl, .mist, .daylight:
            true
        default:
            false
        }
    }

    var colors: [Color] {
        switch self {
        case .midnight:
            [Color(hex: 0x211735, opacity: 0.94), Color(hex: 0x12091F, opacity: 0.98)]
        case .graphite:
            [Color(hex: 0x23252B, opacity: 0.94), Color(hex: 0x111318, opacity: 0.98)]
        case .ocean:
            [Color(hex: 0x102A43, opacity: 0.94), Color(hex: 0x071A2D, opacity: 0.98)]
        case .forest:
            [Color(hex: 0x143326, opacity: 0.94), Color(hex: 0x071B13, opacity: 0.98)]
        case .ember:
            [Color(hex: 0x3B2416, opacity: 0.94), Color(hex: 0x1F0F09, opacity: 0.98)]
        case .rose:
            [Color(hex: 0x35182A, opacity: 0.94), Color(hex: 0x1B0B16, opacity: 0.98)]
        case .pearl:
            [Color(hex: 0xF9F4FF, opacity: 0.92), Color(hex: 0xEFE8F8, opacity: 0.96)]
        case .mist:
            [Color(hex: 0xF3F7FA, opacity: 0.92), Color(hex: 0xE7EEF4, opacity: 0.96)]
        case .daylight:
            [Color(hex: 0xFFF7EA, opacity: 0.92), Color(hex: 0xF4ECDF, opacity: 0.96)]
        }
    }

    var swatch: Color {
        colors.first ?? Color(hex: 0x211735)
    }
}
