import XCTest
import AppKit
import CoreGraphics
@testable import spacemap

/// The strip clips its width into the row left free by other menu bar UI, so a
/// long strip shows a partial one instead of covering the menus or the status
/// items.
final class GlyphStripObstructionTests: GlyphStripTestCase {

    private func allowed(
        position: GlyphStripPosition,
        menuEndX: CGFloat? = nil,
        statusItemsX: CGFloat? = nil,
        notched: Bool = true,
        margin: CGFloat = 6
    ) -> ClosedRange<CGFloat>? {
        geometry(position: position, notched: notched, margin: margin)
            .allowedInterval(menuEndX: menuEndX, statusItemsX: statusItemsX)
    }

    // MARK: - Interval

    func testIntervalIsNilWithoutMeasurements() {
        XCTAssertNil(allowed(position: .leftOfNotch))
        XCTAssertNil(allowed(position: .rightOfNotch))
        XCTAssertNil(allowed(position: .center))
    }

    func testFreePlacementIgnoresObstructions() {
        XCTAssertNil(allowed(position: .custom, menuEndX: 400, statusItemsX: 1500))
    }

    func testLeftOfNotchStopsAtMenusAndNotch() {
        let range = allowed(position: .leftOfNotch, menuEndX: 400)
        XCTAssertEqual(range?.lowerBound, 404) // menus end + gap
        XCTAssertEqual(range?.upperBound, 714) // notch left edge - margin
    }

    func testRightOfNotchStopsAtStatusItems() {
        let range = allowed(position: .rightOfNotch, statusItemsX: 1500)
        XCTAssertEqual(range?.lowerBound, 1014) // notch right edge + margin
        XCTAssertEqual(range?.upperBound, 1496) // first status item - gap
    }

    func testLeftOfNotchStopsAtAnOverlayPastTheMenus() {
        let range = allowed(position: .leftOfNotch, menuEndX: 400, statusItemsX: 500)
        XCTAssertEqual(range?.lowerBound, 404)
        XCTAssertEqual(range?.upperBound, 496)
    }

    func testCenterIsBoundedByBothSides() {
        let range = allowed(position: .center, menuEndX: 400, statusItemsX: 1500, notched: false)
        XCTAssertEqual(range?.lowerBound, 404)
        XCTAssertEqual(range?.upperBound, 1496)
    }

    func testCenterInsideNotchGapIgnoresMenusAndItems() {
        let range = allowed(position: .center, menuEndX: 400, statusItemsX: 1500)
        XCTAssertEqual(range?.lowerBound, 720)
        XCTAssertEqual(range?.upperBound, 1008)
    }

    func testRightOfNotchShowsAMinimumWhenAnItemTucksAtTheNotch() {
        // The item starts 16pt past the anchor, leaving 12pt after the gap:
        // a partial first segment still shows instead of every space hiding.
        let range = allowed(position: .rightOfNotch, statusItemsX: 1030)
        XCTAssertEqual(range?.lowerBound, 1014)
        XCTAssertEqual(range?.upperBound, 1014 + GlyphStrip.minimumVisibleWidth)
    }

    func testPlainRightFloorNeverPassesTheMarginCap() {
        // A menu edge near the row's right end leaves less than the minimum
        // width: the floor may paint over the neighbour, but never past the
        // margin cap the span itself stops at.
        let range = allowed(position: .rightOfNotch, menuEndX: 1700, statusItemsX: 5000, notched: false)
        XCTAssertEqual(range?.lowerBound, 1704)
        XCTAssertEqual(range?.upperBound, row.maxX - 6)
    }

    func testSearchStartsPastEachPositionsOwnSide() {
        func start(_ position: GlyphStripPosition, menuEndX: CGFloat? = 400, notched: Bool = true) -> CGFloat {
            geometry(position: position, notched: notched)
                .searchStartX(menuEndX: menuEndX)
        }
        XCTAssertEqual(start(.leftOfNotch), 404)
        XCTAssertEqual(start(.rightOfNotch), rightArea.minX)
        // `.center` inside the notch gap must not count overlays parked on
        // the menus' side of the bar.
        XCTAssertEqual(start(.center), leftArea.maxX)
        XCTAssertEqual(start(.center, notched: false), 404)
        XCTAssertEqual(start(.rightOfNotch, menuEndX: nil, notched: false), row.minX)
    }

    // MARK: - Frame

    func testWideStripClipsFromTheMenusAndKeepsItsNotchEdge() {
        let frame = placed(
            width: 1000,
            position: .leftOfNotch,
            allowed: allowed(position: .leftOfNotch, menuEndX: 400)
        )
        XCTAssertEqual(frame.maxX, leftArea.maxX - 6)
        XCTAssertEqual(frame.minX, 404)
        XCTAssertEqual(frame.width, 310)
    }

    func testStripThatAlreadyFitsIsNotMoved() {
        let frame = placed(
            width: 100,
            position: .leftOfNotch,
            allowed: allowed(position: .leftOfNotch, menuEndX: 400)
        )
        XCTAssertEqual(frame.maxX, leftArea.maxX - 6)
        XCTAssertEqual(frame.width, 100)
    }

    func testWideRightOfNotchStripClipsBeforeStatusItems() {
        let frame = placed(
            width: 1000,
            position: .rightOfNotch,
            allowed: allowed(position: .rightOfNotch, statusItemsX: 1500)
        )
        XCTAssertEqual(frame.minX, rightArea.minX + 6)
        XCTAssertEqual(frame.maxX, 1496)
        XCTAssertEqual(frame.width, 482)
    }

    func testPlainDisplayRightAnchorSlidesOffStatusItems() {
        let frame = placed(
            width: 1000,
            position: .rightOfNotch,
            notched: false,
            allowed: allowed(position: .rightOfNotch, statusItemsX: 1500, notched: false)
        )
        XCTAssertEqual(frame.maxX, 1496)
        XCTAssertEqual(frame.width, 1000)
    }

    func testWideCenterStripClipsSymmetric() {
        let obstructions = allowed(position: .center, menuEndX: 400, statusItemsX: 1500, notched: false)
        let frame = placed(width: 2000, position: .center, notched: false, allowed: obstructions)
        XCTAssertEqual(frame, CGRect(x: 404, y: row.minY, width: 1092, height: row.height))
    }

    func testNoRoomLeavesAnEmptyStrip() {
        let frame = placed(
            width: 400,
            position: .leftOfNotch,
            allowed: allowed(position: .leftOfNotch, menuEndX: 716)
        )
        // Nothing fits, so the strip paints no glyphs rather than covering the
        // menus.
        XCTAssertEqual(frame.width, 0)
    }

    // MARK: - Window measurement

    private func window(
        pid: Int,
        layer: Int,
        x: Double,
        y: Double = 0,
        width: Double = 60,
        height: Double = 24
    ) -> [String: Any] {
        [
            kCGWindowOwnerPID as String: pid,
            kCGWindowLayer as String: layer,
            kCGWindowBounds as String: ["X": x, "Y": y, "Width": width, "Height": height],
        ]
    }

    private let screen = CGRect(x: 0, y: 0, width: 1728, height: 1117)

    private func startX(
        _ windows: [[String: Any]],
        ownPID: Int = 42,
        afterX: CGFloat = 0
    ) -> CGFloat? {
        GlyphStripMenuBarMeasurement.windowStatusItemsStartX(
            windows: windows,
            exclusionPID: ownPID,
            screenFrame: screen,
            barHeight: 32,
            quartzTop: 0,
            afterX: afterX
        )
    }

    func testStatusItemsStartAtTheLeftmostBarWindow() {
        let windows = [window(pid: 1, layer: 24, x: 1600), window(pid: 2, layer: 25, x: 1500)]
        XCTAssertEqual(startX(windows), 1500)
    }

    func testStatusItemsLayerFloorIsInclusiveButNothingBelowItCounts() {
        // Pin the exact values instead of deriving fixtures from the constant
        // under test: status-bar windows sit at level 25, and the floor is the
        // one level below it. Literal windows keep both honest.
        XCTAssertEqual(NSWindow.Level.statusBar.rawValue, 25)
        XCTAssertEqual(GlyphStripMenuBarMeasurement.statusItemLayerFloor, 24)
        XCTAssertEqual(
            startX([window(pid: 1, layer: 24, x: 1500)]),
            1500,
            "a window at the floor level is a status item"
        )
        XCTAssertNil(
            startX([window(pid: 1, layer: 23, x: 1500)]),
            "a window below the floor is not a status item"
        )
    }

    func testStatusItemsIgnoreOwnWindowsAppWindowsAndFullWidthOverlays() {
        let windows = [
            window(pid: 42, layer: 25, x: 1200), // Spacemap's own strip
            window(pid: 3, layer: 0, x: 900), // normal app window
            window(pid: 4, layer: 24, x: 100, width: 1600, height: 24), // spans the bar
            window(pid: 5, layer: 24, x: 700, height: 200), // too tall for the bar
        ]
        XCTAssertNil(startX(windows))
    }

    func testStatusItemsIgnoreWindowsOnTheStripsOwnSide() {
        // Another overlay parked left of the notch is not in the space a
        // right-of-notch strip grows into.
        let windows = [window(pid: 7, layer: 25, x: 432, width: 319), window(pid: 8, layer: 25, x: 1600)]
        XCTAssertEqual(startX(windows, afterX: 720), 1600)
    }

    func testStatusItemsIgnoreWindowsBelowTheBar() {
        let windows = [window(pid: 6, layer: 24, x: 1500, y: 60)]
        XCTAssertNil(startX(windows))
    }

    // MARK: - Measurement precedence

    private func providers(
        candidates: [GlyphStripMenuBarMeasurement.StatusItemCandidate]?,
        windows: [[String: Any]] = [],
        drawn: @escaping (GlyphStripMenuBarMeasurement.StatusItemCandidate) -> Bool = { _ in true }
    ) -> GlyphStripMenuBarMeasurement.Providers {
        GlyphStripMenuBarMeasurement.Providers(
            isTrusted: { true },
            frontAppMenuFrames: { nil },
            statusItemCandidates: { candidates },
            isStatusItemDrawn: drawn,
            windowList: { windows }
        )
    }

    private func item(_ x: CGFloat, y: CGFloat = 0, pid: pid_t = 7) -> GlyphStripMenuBarMeasurement.StatusItemCandidate {
        GlyphStripMenuBarMeasurement.StatusItemCandidate(
            frame: CGRect(x: x, y: y, width: 60, height: 24),
            ownerPID: pid
        )
    }

    /// Accessibility knows which items are really drawn, so its answer stands
    /// even when the window list points further left onto a hidden item.
    func testAccessibilityEnumerationWinsOverTheWindowList() {
        let providers = providers(
            candidates: [item(1500)],
            windows: [window(pid: 8, layer: 25, x: 1400)]
        )
        XCTAssertEqual(
            GlyphStripMenuBarMeasurement.statusItemsStartX(
                afterX: 0,
                screenFrame: screen,
                barHeight: 32,
                quartzTop: 0,
                providers: providers
            ),
            1500
        )
    }

    /// An enumeration that found nothing is an answer, not a failure: the window
    /// list must not clip the strip onto an item Accessibility excluded.
    func testAccessibilityEnumeratingNothingIsAuthoritative() {
        let providers = providers(
            candidates: [],
            windows: [window(pid: 8, layer: 25, x: 1400)]
        )
        XCTAssertNil(
            GlyphStripMenuBarMeasurement.statusItemsStartX(
                afterX: 0,
                screenFrame: screen,
                barHeight: 32,
                quartzTop: 0,
                providers: providers
            )
        )
    }

    func testWindowListIsTheFallbackWhenAccessibilityCannotEnumerate() {
        let providers = providers(
            candidates: nil,
            windows: [window(pid: 8, layer: 25, x: 1400)]
        )
        XCTAssertEqual(
            GlyphStripMenuBarMeasurement.statusItemsStartX(
                afterX: 0,
                screenFrame: screen,
                barHeight: 32,
                quartzTop: 0,
                providers: providers
            ),
            1400
        )
    }

    /// One app failing to enumerate makes the whole AX answer unusable: the
    /// busy app may own the drawn item, so the window list decides instead.
    func testPartialAccessibilityFailureFallsBackToTheWindowList() {
        let combined = GlyphStripMenuBarMeasurement.combinedCandidates([
            (ownerPID: 7, frames: [CGRect(x: 1500, y: 0, width: 60, height: 24)]),
            (ownerPID: 8, frames: nil),
        ])
        XCTAssertNil(combined, "any failed app enumeration voids the AX answer")

        let providers = providers(
            candidates: combined,
            windows: [window(pid: 9, layer: 25, x: 1400)]
        )
        XCTAssertEqual(
            GlyphStripMenuBarMeasurement.statusItemsStartX(
                afterX: 0,
                screenFrame: screen,
                barHeight: 32,
                quartzTop: 0,
                providers: providers
            ),
            1400,
            "the window list answers when AX could not enumerate completely"
        )
    }

    /// An item sharing this display's x range but sitting in another display's
    /// bar row (vertically stacked) must not clip this display's strip.
    func testStatusItemsOnAnotherDisplaysRowDoNotClipThisDisplay() {
        let providers = providers(candidates: [
            item(1400, y: screen.height), // next display down, same x range
            item(1600),
        ])
        XCTAssertEqual(
            GlyphStripMenuBarMeasurement.statusItemsStartX(
                afterX: 0,
                screenFrame: screen,
                barHeight: 32,
                quartzTop: 0,
                providers: providers
            ),
            1600
        )
    }

    func testHiddenStatusItemsDoNotClipTheStrip() {
        let providers = providers(candidates: [item(1500)], drawn: { _ in false })
        XCTAssertNil(
            GlyphStripMenuBarMeasurement.statusItemsStartX(
                afterX: 0,
                screenFrame: screen,
                barHeight: 32,
                quartzTop: 0,
                providers: providers
            )
        )
    }

    func testBackdropSampleRectFlipsIntoWindowListCoordinates() {
        let rect = GlyphStripBackdropSample.quartzRect(
            appKitFrame: CGRect(x: 100, y: 1000, width: 200, height: 38),
            quartzTop: 1112
        )
        XCTAssertEqual(rect, CGRect(x: 100, y: 74, width: 200, height: 38))
    }
}