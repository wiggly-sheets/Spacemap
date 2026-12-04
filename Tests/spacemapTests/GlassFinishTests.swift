import XCTest
@testable import spacemap

final class GlassFinishTests: XCTestCase {
    func testCuratedFinishesAreUniqueAndSafe() {
        let indices = GlassFinishes.all.map(\.index)
        XCTAssertEqual(Set(indices).count, indices.count, "each finish appears once")
        XCTAssertEqual(Set(GlassFinishes.all.map(\.name)).count, indices.count, "names are unique")
        XCTAssertTrue(indices.allSatisfy { (0...21).contains($0) })
        XCTAssertTrue(indices.allSatisfy { GlassFinishes.isCurated($0) })
        XCTAssertTrue(GlassFinishes.all.allSatisfy { !$0.name.isEmpty })
    }

    func testUncuratedValueKeepsACustomName() {
        XCTAssertEqual(GlassFinishes.name(for: 5), "Custom (5)")
        XCTAssertFalse(GlassFinishes.isCurated(5))
    }

    func testDefaultsUseACuratedFinish() {
        let config = SpacemapConfig.default
        XCTAssertTrue(GlassFinishes.isCurated(config.glassClearVariant))
        XCTAssertTrue(GlassFinishes.isCurated(config.glassRegularVariant))
        XCTAssertTrue(GlassFinishes.isCurated(config.glassTintedVariant))
        XCTAssertTrue(GlassFinishes.isCurated(config.spacesGlassClearVariant))
        XCTAssertTrue(GlassFinishes.isCurated(config.spacesGlassRegularVariant))
        XCTAssertTrue(GlassFinishes.isCurated(config.spacesGlassTintedVariant))
        let strip = GlyphStripConfig()
        XCTAssertTrue(GlassFinishes.isCurated(strip.glassClearVariant))
        XCTAssertTrue(GlassFinishes.isCurated(strip.glassRegularVariant))
        XCTAssertTrue(GlassFinishes.isCurated(strip.glassTintedVariant))
    }
}
