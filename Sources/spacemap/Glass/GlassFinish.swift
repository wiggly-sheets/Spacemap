import Foundation

/// A named Liquid Glass finish. The 22 private `_variant` values collapse to
/// these, one per look that reads differently on screen. Any other value in
/// 0...21 stays valid in a saved config and shows as a custom finish.
struct GlassFinish: Identifiable, Equatable {
    let index: Int
    let name: String

    var id: Int { index }
}

enum GlassFinishes {
    /// Neutral finish per style. Tinted uses the first finish that actually
    /// shows the accent; Clear and Regular each use a finish from their own list.
    static func defaultIndex(for style: HUDGlassStyle) -> Int {
        switch style {
        case .clear: return 11
        case .regular: return 0
        case .tinted: return 2
        }
    }

    /// Variants measured to paint the accent over the desktop.
    static let tintBearing: Set<Int> = [2, 4, 5, 6, 9]

    /// Tinted glass must never render untinted, so a saved or custom variant
    /// outside the tint-bearing set falls back to the tinted default.
    static func tintedVariant(_ index: Int) -> Int {
        tintBearing.contains(index) ? index : defaultIndex(for: .tinted)
    }

    /// Regular's frosted finishes.
    private static let regular: [GlassFinish] = [
        GlassFinish(index: 0, name: "Frosted"),
        GlassFinish(index: 2, name: "Milky"),
        GlassFinish(index: 4, name: "Smoked"),
        GlassFinish(index: 6, name: "Opal"),
    ]

    /// Clear's translucent finishes.
    private static let clear: [GlassFinish] = [
        GlassFinish(index: 11, name: "Prism"),
        GlassFinish(index: 12, name: "Sheer"),
        GlassFinish(index: 14, name: "Crystal"),
        GlassFinish(index: 15, name: "Hairline"),
    ]

    /// Only these variants paint the accent over the desktop. Every other
    /// index drops the tint entirely, so a name for it would be a lie.
    private static let tinted: [GlassFinish] = [
        GlassFinish(index: 9, name: "Wash"),
        GlassFinish(index: 2, name: "Vivid"),
        GlassFinish(index: 6, name: "Deep"),
        GlassFinish(index: 4, name: "Muted"),
    ]

    static func all(for style: HUDGlassStyle) -> [GlassFinish] {
        switch style {
        case .clear: return clear
        case .regular: return regular
        case .tinted: return tinted
        }
    }

    static func isCurated(_ index: Int, style: HUDGlassStyle) -> Bool {
        all(for: style).contains { $0.index == index }
    }

    static func name(for index: Int, style: HUDGlassStyle) -> String {
        all(for: style).first { $0.index == index }?.name ?? "Custom (\(index))"
    }
}
