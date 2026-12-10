import XCTest
import AppKit
import CoreGraphics
@testable import spacemap

/// The sampler keeps one capture per rect, so a frame pass or drag over an
/// unchanged bar skips the window-server round trip.
final class GlyphStripBackdropSamplerTests: XCTestCase {

    // MARK: - Backdrop sampler

    private func tinyImage() -> CGImage? {
        guard let context = CGContext(
            data: nil,
            width: 1,
            height: 1,
            bitsPerComponent: 8,
            bytesPerRow: 0,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else { return nil }
        return context.makeImage()
    }

    func testSamplerCapturesOncePerRectAndAgainWhenForcedOrCleared() {
        var captures = 0
        let image = tinyImage()
        let sampler = GlyphStripBackdropSampler { _, _ in
            captures += 1
            return image
        }
        let rectA = CGRect(x: 0, y: 0, width: 100, height: 32)
        let rectB = CGRect(x: 50, y: 0, width: 100, height: 32)

        XCTAssertTrue(sampler.refresh(rect: rectA, belowWindow: 1))
        XCTAssertNotNil(sampler.image)
        XCTAssertFalse(sampler.refresh(rect: rectA, belowWindow: 1), "an unchanged rect reuses the capture")
        XCTAssertEqual(captures, 1)

        XCTAssertTrue(sampler.refresh(rect: rectB, belowWindow: 1), "a moved strip recaptures")
        XCTAssertTrue(sampler.refresh(rect: rectB, belowWindow: 1, force: true), "the timer's forced pass recaptures")
        XCTAssertEqual(captures, 3)

        sampler.clear()
        XCTAssertNil(sampler.image)
        XCTAssertTrue(sampler.refresh(rect: rectB, belowWindow: 1), "a cleared sampler captures again")
        XCTAssertEqual(captures, 4)
    }

    /// A refused capture (no permission yet, window off screen) must not stick:
    /// the sampler retries on the next pass instead of caching the rect as if
    /// it held pixels.
    func testSamplerRetriesAfterANilCapture() {
        var captures = 0
        let image = tinyImage()
        let sampler = GlyphStripBackdropSampler { _, _ in
            captures += 1
            return captures > 1 ? image : nil
        }
        let rect = CGRect(x: 0, y: 0, width: 100, height: 32)

        XCTAssertTrue(sampler.refresh(rect: rect, belowWindow: 1), "the attempt itself reports a pass")
        XCTAssertNil(sampler.image, "a refused capture paints nothing")
        XCTAssertEqual(captures, 1)

        XCTAssertTrue(sampler.refresh(rect: rect, belowWindow: 1), "the nil image retries on the same rect")
        XCTAssertNotNil(sampler.image)
        XCTAssertEqual(captures, 2)

        XCTAssertFalse(sampler.refresh(rect: rect, belowWindow: 1), "a successful capture sticks")
        XCTAssertEqual(captures, 2)
    }

}
