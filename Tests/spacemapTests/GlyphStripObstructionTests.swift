import XCTest
import AppKit
import CoreGraphics
@testable import spacemap

/// The strip clips its width into the row left free by other menu bar UI, so a
/// long strip shows a partial one instead of covering the menus or the status
/// items.
final class GlyphStripObstructionTests: GlyphStripTestCase {

    private func interval(
        position: GlyphStripPosition,
        menuEndX: CGFloat? = nil,
        statusItemsX: CGFloat? = nil,
        notched: Bool = true,
        margin: CGFloat = 6
    ) -> ClosedRange<CGFloat>? {
        GlyphStrip.obstructionInterval(
            menuBarRow: row,
            leftNotchArea: notched ? leftArea : nil,
            rightNotchArea: notched ? rightArea : nil,
            position: position,
            margin: margin,
            menuEndX: menuEndX,
            statusItemsX: statusItemsX
        )
    }

    // MARK: - Interval

    func testIntervalIsNilWithoutMeasurements() {
        XCTAssertNil(interval(position: .leftOfNotch))
        XCTAssertNil(interval(position: .rightOfNotch))
        XCTAssertNil(interval(position: .center))
    }

    func testFreePlacementIgnoresObstructions() {
        XCTAssertNil(interval(position: .custom, menuEndX: 400, statusItemsX: 1500))
    }

    func testLeftOfNotchStopsAtMenusAndNotch() {
        let range = interval(position: .leftOfNotch, menuEndX: 400)
        XCTAssertEqual(range?.lowerBound, 404) // menus end + gap
        XCTAssertEqual(range?.upperBound, 714) // notch left edge - margin
    }

    func testRightOfNotchStopsAtStatusItems() {
        let range = interval(position: .rightOfNotch, statusItemsX: 1500)
        XCTAssertEqual(range?.lowerBound, 1014) // notch right edge + margin
        XCTAssertEqual(range?.upperBound, 1496) // first status item - gap
    }

    func testLeftOfNotchStopsAtAnOverlayPastTheMenus() {
        let range = interval(position: .leftOfNotch, menuEndX: 400, statusItemsX: 500)
        XCTAssertEqual(range?.lowerBound, 404)
        XCTAssertEqual(range?.upperBound, 496)
    }

    func testCenterIsBoundedByBothSides() {
        let range = interval(position: .center, menuEndX: 400, statusItemsX: 1500, notched: false)
        XCTAssertEqual(range?.lowerBound, 404)
        XCTAssertEqual(range?.upperBound, 1496)
    }

    func testCenterInsideNotchGapIgnoresMenusAndItems() {
        let range = interval(position: .center, menuEndX: 400, statusItemsX: 1500)
        XCTAssertEqual(range?.lowerBound, 720)
        XCTAssertEqual(range?.upperBound, 1008)
    }

    func testRightOfNotchShowsAMinimumWhenAnItemTucksAtTheNotch() {
        // The item starts 16pt past the anchor, leaving 12pt after the gap:
        // a partial first segment still shows instead of every space hiding.
        let range = interval(position: .rightOfNotch, statusItemsX: 1030)
        XCTAssertEqual(range?.lowerBound, 1014)
        XCTAssertEqual(range?.upperBound, 1014 + GlyphStrip.minimumVisibleWidth)
    }

    func testSearchStartsPastEachPositionsOwnSide() {
        func start(_ position: GlyphStripPosition, menuEndX: CGFloat? = 400, notched: Bool = true) -> CGFloat {
            GlyphStrip.obstructionSearchStartX(
                menuBarRow: row,
                leftNotchArea: notched ? leftArea : nil,
                rightNotchArea: notched ? rightArea : nil,
                position: position,
                menuEndX: menuEndX
            )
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
            obstructions: interval(position: .leftOfNotch, menuEndX: 400)
        )
        XCTAssertEqual(frame.maxX, leftArea.maxX - 6)
        XCTAssertEqual(frame.minX, 404)
        XCTAssertEqual(frame.width, 310)
    }

    func testStripThatAlreadyFitsIsNotMoved() {
        let frame = placed(
            width: 100,
            position: .leftOfNotch,
            obstructions: interval(position: .leftOfNotch, menuEndX: 400)
        )
        XCTAssertEqual(frame.maxX, leftArea.maxX - 6)
        XCTAssertEqual(frame.width, 100)
    }

    func testWideRightOfNotchStripClipsBeforeStatusItems() {
        let frame = placed(
            width: 1000,
            position: .rightOfNotch,
            obstructions: interval(position: .rightOfNotch, statusItemsX: 1500)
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
            obstructions: interval(position: .rightOfNotch, statusItemsX: 1500, notched: false)
        )
        XCTAssertEqual(frame.maxX, 1496)
        XCTAssertEqual(frame.width, 1000)
    }

    func testWideCenterStripClipsSymmetric() {
        let obstructions = interval(position: .center, menuEndX: 400, statusItemsX: 1500, notched: false)
        let frame = placed(width: 2000, position: .center, notched: false, obstructions: obstructions)
        XCTAssertEqual(frame, CGRect(x: 404, y: row.minY, width: 1092, height: row.height))
    }

    func testNoRoomLeavesAnEmptyStrip() {
        let frame = placed(
            width: 400,
            position: .leftOfNotch,
            obstructions: interval(position: .leftOfNotch, menuEndX: 716)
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
        ScreenContext.statusItemsStartX(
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

    func testBackdropSampleRectFlipsIntoWindowListCoordinates() {
        let rect = GlyphStripBackdropSample.quartzRect(
            appKitFrame: CGRect(x: 100, y: 1000, width: 200, height: 38),
            quartzTop: 1112
        )
        XCTAssertEqual(rect, CGRect(x: 100, y: 74, width: 200, height: 38))
    }
}
