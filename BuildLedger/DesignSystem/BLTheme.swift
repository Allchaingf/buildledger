//
//  BLTheme.swift
//  BuildLedger
//
//  Design system: blueprint-card aesthetic — graphite panels, blueprint blue,
//  safety-yellow accents. All colors defined as exact hex values so the look is
//  consistent across light/dark and never relies on default SwiftUI styling.
//

import SwiftUI

// MARK: - Color from hex

extension Color {
    /// Build a Color from a 6-digit hex string (e.g. "1B2A3A").
    init(hex: String) {
        let cleaned = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var rgb: UInt64 = 0
        Scanner(string: cleaned).scanHexInt64(&rgb)
        let r = Double((rgb & 0xFF0000) >> 16) / 255.0
        let g = Double((rgb & 0x00FF00) >> 8) / 255.0
        let b = Double(rgb & 0x0000FF) / 255.0
        self.init(.sRGB, red: r, green: g, blue: b, opacity: 1.0)
    }
}

// MARK: - Theme palette

/// Central palette. Colors adapt to the active color scheme where it matters,
/// but the brand hues (blueprint blue, safety yellow) stay constant.
enum BLColor {
    // Brand
    static let blueprint   = Color(hex: "1C3A5E")   // deep blueprint blue
    static let blueprintHi = Color(hex: "2E5A8C")   // lighter blueprint
    static let cyanLine    = Color(hex: "5EC8E5")   // blueprint line cyan
    static let safety      = Color(hex: "FFC400")   // safety yellow
    static let safetyDeep  = Color(hex: "F4A100")   // amber
    static let graphite    = Color(hex: "23272E")   // graphite panel
    static let graphiteHi  = Color(hex: "30353E")

    // Semantic
    static let success     = Color(hex: "3FB984")
    static let warning     = Color(hex: "F4A100")
    static let danger      = Color(hex: "E5544B")
    static let info        = Color(hex: "4C8DD6")

    /// Surface that flips with the color scheme.
    static func surface(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? Color(hex: "171A1F") : Color(hex: "F4F6FA")
    }

    /// Card background that flips with the color scheme.
    static func card(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? Color(hex: "21262E") : Color(hex: "FFFFFF")
    }

    /// Elevated/secondary card fill.
    static func cardAlt(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? Color(hex: "2A313B") : Color(hex: "ECEFF5")
    }

    static func primaryText(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? Color(hex: "F2F5FA") : Color(hex: "1A2230")
    }

    static func secondaryText(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? Color(hex: "9AA6B8") : Color(hex: "5C6A80")
    }

    static func hairline(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? Color.white.opacity(0.08) : Color.black.opacity(0.08)
    }
}

// MARK: - Gradients

enum BLGradient {
    static let blueprint = LinearGradient(
        gradient: Gradient(colors: [BLColor.blueprint, BLColor.blueprintHi]),
        startPoint: .topLeading, endPoint: .bottomTrailing)

    static let graphite = LinearGradient(
        gradient: Gradient(colors: [BLColor.graphiteHi, BLColor.graphite]),
        startPoint: .top, endPoint: .bottom)

    static let safety = LinearGradient(
        gradient: Gradient(colors: [BLColor.safety, BLColor.safetyDeep]),
        startPoint: .topLeading, endPoint: .bottomTrailing)

    static func splash(_ phase: Double) -> LinearGradient {
        LinearGradient(
            gradient: Gradient(colors: [
                Color(hex: "0E1B2C"),
                Color(hex: "16314E").opacity(0.9 + 0.1 * phase),
                Color(hex: "1C3A5E")
            ]),
            startPoint: .topLeading, endPoint: .bottomTrailing)
    }
}

// MARK: - Typography

enum BLFont {
    static func display(_ size: CGFloat) -> Font { .system(size: size, weight: .heavy, design: .rounded) }
    static func title(_ size: CGFloat = 22) -> Font { .system(size: size, weight: .bold, design: .rounded) }
    static func headline(_ size: CGFloat = 17) -> Font { .system(size: size, weight: .semibold, design: .rounded) }
    static func body(_ size: CGFloat = 15) -> Font { .system(size: size, weight: .regular, design: .default) }
    static func mono(_ size: CGFloat = 14) -> Font { .system(size: size, weight: .semibold, design: .monospaced) }
    static func caption(_ size: CGFloat = 12) -> Font { .system(size: size, weight: .medium, design: .rounded) }
    static func label(_ size: CGFloat = 11) -> Font { .system(size: size, weight: .bold, design: .rounded) }
}

// MARK: - Spacing & metrics

enum BLMetric {
    static let radius: CGFloat = 18
    static let radiusSmall: CGFloat = 12
    static let pad: CGFloat = 16
    static let padSmall: CGFloat = 10
    static let cardShadow: CGFloat = 14
}

// MARK: - Preference enums (persisted in AppSettings)

enum AppTheme: String, CaseIterable, Identifiable, Codable {
    case system, light, dark
    var id: String { rawValue }
    var label: String {
        switch self {
        case .system: return "System"
        case .light:  return "Light"
        case .dark:   return "Dark"
        }
    }
    var icon: String {
        switch self {
        case .system: return "circle.lefthalf.fill"
        case .light:  return "sun.max.fill"
        case .dark:   return "moon.fill"
        }
    }
    var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light:  return .light
        case .dark:   return .dark
        }
    }
}

enum UnitSystem: String, CaseIterable, Identifiable, Codable {
    case metric, imperial
    var id: String { rawValue }
    var label: String { self == .metric ? "Metric (m, m²)" : "Imperial (ft, ft²)" }
    var lengthUnit: String { self == .metric ? "m" : "ft" }
    var areaUnit: String { self == .metric ? "m²" : "ft²" }
}
