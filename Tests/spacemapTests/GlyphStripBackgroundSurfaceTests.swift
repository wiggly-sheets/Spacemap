import XCTest
@testable import spacemap

/// The surface the strip actually paints behind its glyphs: the material, the
/// fill opacity and whether the panel casts a shadow all come from one
/// resolution, so a promoted cover can never paint without its shadow.
final class GlyphStripBackgroundSurfaceTests: XCTestCase {

    /// Covering menu bar items with no captured bar needs an opaque fill: the
    /// covered items must not read through the glyphs.
    func testCoverWithoutABarSamplePromotesToSolidAndCastsAShadow() {
        let surface = GlyphStrip.backgroundSurface(
            material: .none,
            opacity: 0.35,
            coveringItems: true,
            hasBackdropSample: false
        )

        XCTAssertEqual(surface.material, .solid)
        XCTAssertEqual(surface.opacity, GlyphStrip.coverFallbackOpacity)
        XCTAssertTrue(surface.samplesBarPixels, "the sample must keep refreshing")
        XCTAssertTrue(surface.castsShadow, "a promoted cover is a painted surface")
    }

    /// A captured bar is the backdrop: the material stays off and the captured
    /// pixels paint the covered items away.
    func testCapturedBarKeepsTheMaterialOffAndDropsTheShadow() {
        let surface = GlyphStrip.backgroundSurface(
            material: .none,
            opacity: 0.35,
            coveringItems: true,
            hasBackdropSample: true
        )

        XCTAssertEqual(surface.material, .none)
        XCTAssertEqual(surface.opacity, 0.35)
        XCTAssertTrue(surface.samplesBarPixels)
        XCTAssertFalse(surface.castsShadow, "ink-only pixels would cast an outline shadow")
    }

    /// A configured material keeps its own opacity; only the promoted `.none`
    /// fallback needs raising. Shadow follows whatever paints.
    func testConfiguredMaterialKeepsItsOpacityAndCastsItsOwnShadow() {
        let solid = GlyphStrip.backgroundSurface(
            material: .solid,
            opacity: 0.4,
            coveringItems: true,
            hasBackdropSample: false
        )
        XCTAssertEqual(solid.material, .solid)
        XCTAssertEqual(solid.opacity, 0.4)
        XCTAssertFalse(solid.samplesBarPixels)
        XCTAssertTrue(solid.castsShadow)

        let uncovered = GlyphStrip.backgroundSurface(
            material: .none,
            opacity: 0.35,
            coveringItems: false,
            hasBackdropSample: false
        )
        XCTAssertEqual(uncovered.material, .none)
        XCTAssertFalse(uncovered.samplesBarPixels)
        XCTAssertFalse(uncovered.castsShadow)
    }
}