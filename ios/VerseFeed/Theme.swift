import SwiftUI

/// One setting themes everything: the background behind every screen and light or dark UI.
enum ThemeStyle: Int, CaseIterable, Identifiable {
    case colorful = 0
    case blurLight = 1
    case blurDark = 2
    case custom = 3 // one colour of your own (see Custom)

    var id: Int { rawValue }
    var label: String { ["Colorful", "Light", "Dark", "Custom"][rawValue] }
    /// Light UI (dark words): Light, or a custom colour pale enough for them.
    var isLight: Bool { self == .blurLight || (self == .custom && Custom.isLight(Custom.background)) }
}

/// The Custom theme's background colour, and every theme's bubbles: their colour, speed and number.
enum Custom {
    static let defaultBackground: UInt32 = 0x312E81, defaultBubbles: UInt32 = 0xFFFFFF

    private static func color(_ key: String, _ def: UInt32) -> UInt32 {
        let d = UserDefaults.standard
        return d.object(forKey: key) == nil ? def : UInt32(truncatingIfNeeded: d.integer(forKey: key)) & 0xFFFFFF
    }

    static var background: UInt32 { color("custom_bg", defaultBackground) }

    /// Every theme has bubbles of your own colour, speed and number, each theme its own (Custom's keys
    /// have no suffix; they were there first).
    static func key(_ k: String, _ s: ThemeStyle) -> String { s == .custom ? k : "\(k)_\(s.rawValue)" }
    static func bubbles(_ s: ThemeStyle) -> UInt32 { color(key("bubble_color", s), defaultBubbles) }
    /// 0 (still) to 3; 1 as usual.
    static func speed(_ s: ThemeStyle) -> Double {
        let d = UserDefaults.standard, k = key("bubble_speed", s)
        return d.object(forKey: k) == nil ? 1 : Double(max(0, min(300, d.integer(forKey: k)))) / 100
    }
    /// 0 to 40; 14 as usual.
    static func count(_ s: ThemeStyle) -> Int {
        let d = UserDefaults.standard, k = key("bubble_amount", s)
        return d.object(forKey: k) == nil ? 14 : max(0, min(40, d.integer(forKey: k)))
    }

    /// WCAG relative luminance above which dark words read better than white ones (as on Android and the web).
    static func isLight(_ c: UInt32) -> Bool {
        func lin(_ v: UInt32) -> Double {
            let x = Double(v & 0xFF) / 255
            return x <= 0.03928 ? x / 12.92 : pow((x + 0.055) / 1.055, 2.4)
        }
        return 0.2126 * lin(c >> 16) + 0.7152 * lin(c >> 8) + 0.0722 * lin(c) > 0.36
    }

    /// The background's two ends: a little lighter at the top left, a little darker at the bottom right.
    static func ends(_ c: UInt32) -> PalettePair {
        let base = RGB.hex(c)
        return PalettePair(a: base.mix(RGB(r: 1, g: 1, b: 1), 0.1), b: RGB(r: base.r * 0.72, g: base.g * 0.72, b: base.b * 0.72))
    }

    static func hex(_ c: Color) -> UInt32 {
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        UIColor(c).getRed(&r, green: &g, blue: &b, alpha: &a)
        func v(_ x: CGFloat) -> UInt32 { UInt32(max(0, min(255, (x * 255).rounded()))) }
        return (v(r) << 16) | (v(g) << 8) | v(b)
    }
}

struct RGB: Equatable {
    var r: Double, g: Double, b: Double

    static func hex(_ v: UInt32) -> RGB {
        RGB(r: Double((v >> 16) & 0xFF) / 255, g: Double((v >> 8) & 0xFF) / 255, b: Double(v & 0xFF) / 255)
    }

    func mix(_ o: RGB, _ t: Double) -> RGB {
        RGB(r: r + (o.r - r) * t, g: g + (o.g - g) * t, b: b + (o.b - b) * t)
    }

    var color: Color { Color(red: r, green: g, blue: b) }
}

struct PalettePair: Equatable {
    var a: RGB
    var b: RGB

    func mix(_ o: PalettePair, _ t: Double) -> PalettePair { PalettePair(a: a.mix(o.a, t), b: b.mix(o.b, t)) }
}

enum Palettes {
    private static let raw: [(UInt32, UInt32)] = [
        (0x1E1B4B, 0x4338CA), (0x0F172A, 0x0E7490), (0x052E16, 0x15803D), (0x3B0764, 0x9333EA),
        (0x431407, 0xB8400B), (0x172554, 0x2563EB), (0x4C0519, 0xBE123C), (0x1C1917, 0x57534E),
        (0x042F2E, 0x0F766E), (0x3A1D04, 0x95590A),
    ]
    static let all: [PalettePair] = raw.map { PalettePair(a: RGB.hex($0.0), b: RGB.hex($0.1)) }

    static func forVerse(_ i: Int) -> PalettePair { all[((i % all.count) + all.count) % all.count] }
}

enum Accent {
    static let a = Color(red: 0x37 / 255, green: 0x30 / 255, blue: 0xA3 / 255)
    static let b = Color(red: 0x7C / 255, green: 0x3A / 255, blue: 0xED / 255)
    static var gradient: LinearGradient {
        LinearGradient(colors: [a, b], startPoint: .topLeading, endPoint: .bottomTrailing)
    }
}

/// Colours for menus (home, browse, search, settings).
struct UIColors {
    let text: Color
    let subtext: Color
    let surface: Color
    let stroke: Color
    let sheet: Color
    let track: Color

    static func of(_ s: ThemeStyle) -> UIColors {
        if s.isLight {
            return UIColors(text: Color(red: 0.11, green: 0.106, blue: 0.122),
                            subtext: Color(red: 0.373, green: 0.361, blue: 0.408),
                            surface: Color.white.opacity(0.65), stroke: Color.black.opacity(0.12),
                            sheet: Color.white.opacity(0.97), track: Color.black.opacity(0.08))
        }
        return UIColors(text: Color(red: 0.949, green: 0.945, blue: 0.965),
                        subtext: Color(red: 0.702, green: 0.694, blue: 0.741),
                        surface: Color.white.opacity(0.12), stroke: Color.white.opacity(0.16),
                        sheet: Color(red: 0.11, green: 0.114, blue: 0.141).opacity(0.97),
                        track: Color.black.opacity(0.22))
    }
}

/// Colours for the verse feed, to suit the background.
struct FeedColors {
    let text: Color
    let sub: Color
    let boxFill: Color
    let boxStroke: Color
    let pill: Color

    static func of(_ s: ThemeStyle) -> FeedColors {
        switch s {
        case .custom:
            return of(s.isLight ? .blurLight : .colorful)
        case .blurLight:
            let ink = Color(red: 0.114, green: 0.125, blue: 0.145)
            return FeedColors(text: ink, sub: ink.opacity(0.6), boxFill: Color.white.opacity(0.62),
                              boxStroke: Color.black.opacity(0.12), pill: Color.black.opacity(0.07))
        case .blurDark:
            return FeedColors(text: .white, sub: Color.white.opacity(0.6), boxFill: Color.white.opacity(0.08),
                              boxStroke: Color.white.opacity(0.15), pill: Color.white.opacity(0.12))
        case .colorful:
            return FeedColors(text: .white, sub: Color.white.opacity(0.7), boxFill: Color.white.opacity(0.12),
                              boxStroke: Color.white.opacity(0.25), pill: Color.white.opacity(0.15))
        }
    }
}

func clamp01(_ v: Double) -> Double { max(0, min(1, v)) }

func easeOut(_ t: Double) -> Double {
    let u = 1 - t
    return 1 - u * u * u
}
