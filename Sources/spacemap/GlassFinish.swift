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
    /// Neutral finish used by new configs.
    static let defaultIndex = 0

    /// Tinted configs start on the first finish that actually shows the tint:
    /// most variants swallow the accent, so a neutral default would look untinted.
    static func defaultIndex(for style: HUDGlassStyle) -> Int {
        style == .tinted ? 2 : 0
    }

    /// Variants measured to paint the accent over the desktop.
    static let tintBearing: Set<Int> = [2, 4, 5, 6, 9]

    /// Tinted glass must never render untinted, so a saved or custom variant
    /// outside the tint-bearing set falls back to the tinted default.
    static func tintedVariant(_ index: Int) -> Int {
        tintBearing.contains(index) ? index : defaultIndex(for: .tinted)
    }

    /// Clear and Regular share one set: the same `_variant` index reads as the
    /// same translucency family on either material.
    private static let material: [GlassFinish] = [
        GlassFinish(index: 0, name: "Frosted"),
        GlassFinish(index: 2, name: "Milky"),
        GlassFinish(index: 4, name: "Smoked"),
        GlassFinish(index: 6, name: "Opal"),
        GlassFinish(index: 11, name: "Prism"),
        GlassFinish(index: 12, name: "Sheer"),
        GlassFinish(index: 14, name: "Crystal"),
        GlassFinish(index: 15, name: "Hairline"),
    ]

    /// Only these variants paint the accent over the desktop. Every other
    /// index drops the tint entirely, so a name for it would be a lie.
    private static let tinted: [GlassFinish] = [
        GlassFinish(index: 9, name: "Apricot"),
        GlassFinish(index: 2, name: "Tangerine"),
        GlassFinish(index: 6, name: "Ember"),
        GlassFinish(index: 4, name: "Umber"),
    ]

    static func all(for style: HUDGlassStyle) -> [GlassFinish] {
        style == .tinted ? tinted : material
    }

    static func isCurated(_ index: Int, style: HUDGlassStyle) -> Bool {
        all(for: style).contains { $0.index == index }
    }

    static func name(for index: Int, style: HUDGlassStyle) -> String {
        all(for: style).first { $0.index == index }?.name ?? "Custom (\(index))"
    }
}
