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

    static let all: [GlassFinish] = [
        GlassFinish(index: 0, name: "Frosted"),
        GlassFinish(index: 2, name: "Milky"),
        GlassFinish(index: 4, name: "Smoked"),
        GlassFinish(index: 6, name: "Opal"),
        GlassFinish(index: 11, name: "Prism"),
        GlassFinish(index: 12, name: "Sheer"),
        GlassFinish(index: 14, name: "Crystal"),
        GlassFinish(index: 15, name: "Hairline"),
    ]

    static func isCurated(_ index: Int) -> Bool {
        all.contains { $0.index == index }
    }

    static func name(for index: Int) -> String {
        all.first { $0.index == index }?.name ?? "Custom (\(index))"
    }
}
