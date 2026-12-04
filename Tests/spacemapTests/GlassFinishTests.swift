import XCTest
@testable import spacemap

final class GlassFinishTests: XCTestCase {
    func testEveryStyleCuratesUniqueFinishes() {
        for style in [HUDGlassStyle.clear, .regular, .tinted] {
            let indices = GlassFinishes.all(for: style).map(\.index)
            let names = GlassFinishes.all(for: style).map(\.name)
            XCTAssertEqual(Set(indices).count, indices.count, "each finish appears once")
            XCTAssertEqual(Set(names).count, names.count, "names are unique")
            XCTAssertTrue(indices.allSatisfy { (0...21).contains($0) })
            XCTAssertTrue(indices.allSatisfy { GlassFinishes.isCurated($0, style: style) })
            XCTAssertTrue(names.allSatisfy { !$0.isEmpty })
        }
    }

    func testTintedUsesItsOwnNames() {
        XCTAssertEqual(GlassFinishes.name(for: 0, style: .tinted), "Accent")
        XCTAssertEqual(GlassFinishes.name(for: 0, style: .clear), "Frosted")
        XCTAssertEqual(GlassFinishes.name(for: 6, style: .tinted), "Midnight")
        XCTAssertEqual(GlassFinishes.name(for: 12, style: .clear), "Sheer")
        XCTAssertFalse(GlassFinishes.isCurated(12, style: .tinted))
    }

    func testUncuratedValueKeepsACustomName() {
        XCTAssertEqual(GlassFinishes.name(for: 5, style: .clear), "Custom (5)")
        XCTAssertEqual(GlassFinishes.name(for: 3, style: .tinted), "Custom (3)")
        XCTAssertFalse(GlassFinishes.isCurated(5, style: .regular))
    }

    func testDefaultsUseACuratedFinishForTheirStyle() {
        let config = SpacemapConfig.default
        XCTAssertTrue(GlassFinishes.isCurated(config.glassClearVariant, style: .clear))
        XCTAssertTrue(GlassFinishes.isCurated(config.glassRegularVariant, style: .regular))
        XCTAssertTrue(GlassFinishes.isCurated(config.glassTintedVariant, style: .tinted))
        XCTAssertTrue(GlassFinishes.isCurated(config.spacesGlassClearVariant, style: .clear))
        XCTAssertTrue(GlassFinishes.isCurated(config.spacesGlassRegularVariant, style: .regular))
        XCTAssertTrue(GlassFinishes.isCurated(config.spacesGlassTintedVariant, style: .tinted))
        let strip = GlyphStripConfig()
        XCTAssertTrue(GlassFinishes.isCurated(strip.glassClearVariant, style: .clear))
        XCTAssertTrue(GlassFinishes.isCurated(strip.glassRegularVariant, style: .regular))
        XCTAssertTrue(GlassFinishes.isCurated(strip.glassTintedVariant, style: .tinted))
    }
}
