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

    /// Tint hides most of the material, so the same indices render as
    /// different looks and get their own names.
    private static let tinted: [GlassFinish] = [
        GlassFinish(index: 0, name: "Accent"),
        GlassFinish(index: 2, name: "Shaded Accent"),
        GlassFinish(index: 4, name: "Ink"),
        GlassFinish(index: 6, name: "Midnight"),
        GlassFinish(index: 11, name: "Prism"),
        GlassFinish(index: 14, name: "Crystal"),
        GlassFinish(index: 15, name: "Hairline"),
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
