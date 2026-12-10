import XCTest
import AppKit
import CoreGraphics
@testable import spacemap

/// The obstruction cache: one reading per screen, anchor and bar geometry, so
/// a drag or repaint does not re-read Accessibility and the window list.
final class GlyphStripObstructionCacheTests: GlyphStripTestCase {

    private let screen = CGRect(x: 0, y: 0, width: 1728, height: 1117)

    // MARK: - Obstruction cache

    private func cache(
        now: @escaping () -> Date,
        itemReads: @escaping () -> Void,
        itemStartX: @escaping (CGFloat) -> CGFloat? = { $0 + 500 },
        quartzTop: @escaping (CGRect) -> CGFloat = { _ in 0 }
    ) -> GlyphStripObstructionCache {
        GlyphStripObstructionCache(
            now: now,
            menuEndX: { _ in
                itemReads()
                return 400
            },
            statusItemsX: { afterX, _, _, _ in
                itemReads()
                return itemStartX(afterX)
            },
            quartzTop: quartzTop
        )
    }

    /// Switching position inside the cache window changes where measurement
    /// starts, so the previous anchor's status items must not be reused.
    func testCacheMeasuresAgainWhenTheAnchorChanges() {
        var timestamp = Date(timeIntervalSinceReferenceDate: 0)
        var reads = 0
        let cache = cache(now: { timestamp }, itemReads: { reads += 1 })
        let left = geometry(position: .leftOfNotch)
        let right = geometry(position: .rightOfNotch)

        let first = cache.measurement(geometry: left, screenFrame: screen, barHeight: 32)
        let reused = cache.measurement(geometry: left, screenFrame: screen, barHeight: 32)
        XCTAssertEqual(reads, 2, "the first pass reads both sources")
        XCTAssertEqual(first, reused, "an unchanged anchor reuses the measurement")
        XCTAssertEqual(reused.statusItemsX, 904)

        timestamp = timestamp.addingTimeInterval(0.1)
        let switched = cache.measurement(geometry: right, screenFrame: screen, barHeight: 32)
        XCTAssertEqual(reads, 3, "only the status items re-read: the menu edge is still cached")
        XCTAssertEqual(switched.statusItemsX, 1508)
    }

    func testCacheExpiresTheMeasurementAfterTheCacheWindow() {
        var timestamp = Date(timeIntervalSinceReferenceDate: 0)
        var reads = 0
        let cache = cache(now: { timestamp }, itemReads: { reads += 1 })
        let left = geometry(position: .leftOfNotch)

        _ = cache.measurement(geometry: left, screenFrame: screen, barHeight: 32)
        timestamp = timestamp.addingTimeInterval(GlyphStripObstructionCache.maxAge - 0.1)
        _ = cache.measurement(geometry: left, screenFrame: screen, barHeight: 32)
        XCTAssertEqual(reads, 2, "inside the cache window the measurement is reused")

        timestamp = timestamp.addingTimeInterval(0.2)
        _ = cache.measurement(geometry: left, screenFrame: screen, barHeight: 32)
        XCTAssertEqual(reads, 4, "expiry reads both sources again")
    }

    func testCacheReportsStaleSoTheIdleTimerReappliesTheFrame() {
        var timestamp = Date(timeIntervalSinceReferenceDate: 0)
        let cache = cache(now: { timestamp }, itemReads: {})

        // Never measured is not stale: free placement never measures, and the
        // idle timer must not spin a frame pass for it on every tick.
        XCTAssertFalse(cache.isStale(at: timestamp), "a cache that never measured cannot be stale")

        _ = cache.measurement(geometry: geometry(position: .leftOfNotch), screenFrame: screen, barHeight: 32)

        XCTAssertFalse(
            cache.isStale(at: timestamp.addingTimeInterval(GlyphStripObstructionCache.staleAge - 0.1))
        )
        XCTAssertTrue(
            cache.isStale(at: timestamp.addingTimeInterval(GlyphStripObstructionCache.staleAge))
        )

        cache.clear()
        XCTAssertFalse(
            cache.isStale(at: timestamp),
            "clearing drops the reading; invalidation re-applies the frame itself"
        )
    }

    /// The injected clock drives isStale when no timestamp is passed, so tests
    /// and the timer share one seam.
    func testCacheStalenessFollowsTheInjectedClock() {
        var timestamp = Date(timeIntervalSinceReferenceDate: 0)
        let cache = cache(now: { timestamp }, itemReads: {})
        _ = cache.measurement(geometry: geometry(position: .leftOfNotch), screenFrame: screen, barHeight: 32)

        timestamp = timestamp.addingTimeInterval(GlyphStripObstructionCache.staleAge)
        XCTAssertTrue(cache.isStale(), "the default timestamp comes from the injected clock")
    }

    /// A row resize changes what counts as a status item, so it busts the
    /// cached reading even inside the cache window.
    func testCacheMeasuresAgainWhenTheBarHeightChanges() {
        let timestamp = Date(timeIntervalSinceReferenceDate: 0)
        var reads = 0
        let cache = cache(now: { timestamp }, itemReads: { reads += 1 })
        let left = geometry(position: .leftOfNotch)

        _ = cache.measurement(geometry: left, screenFrame: screen, barHeight: 32)
        _ = cache.measurement(geometry: left, screenFrame: screen, barHeight: 32)
        XCTAssertEqual(reads, 2, "an unchanged height reuses the reading")

        _ = cache.measurement(geometry: left, screenFrame: screen, barHeight: 48)
        XCTAssertEqual(reads, 3, "only the status items re-read: the menu edge is height-independent")
    }

    /// The quartz top derives from the main display's height, so a main-display
    /// resize moves it under an unchanged secondary frame: the y-filtered
    /// reading must not outlive that move.
    func testCacheMeasuresAgainWhenTheQuartzTopChanges() {
        let timestamp = Date(timeIntervalSinceReferenceDate: 0)
        var top: CGFloat = 0
        var reads = 0
        let cache = cache(now: { timestamp }, itemReads: { reads += 1 }, quartzTop: { _ in top })
        let left = geometry(position: .leftOfNotch)

        _ = cache.measurement(geometry: left, screenFrame: screen, barHeight: 32)
        _ = cache.measurement(geometry: left, screenFrame: screen, barHeight: 32)
        XCTAssertEqual(reads, 2, "an unchanged quartz top reuses the reading")

        top = 100
        _ = cache.measurement(geometry: left, screenFrame: screen, barHeight: 32)
        XCTAssertEqual(reads, 3, "only the status items re-read: the menu edge is top-independent")
    }

}
