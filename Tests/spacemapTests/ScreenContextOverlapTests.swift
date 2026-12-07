import XCTest
@testable import spacemap

final class ScreenContextOverlapTests: XCTestCase {
    /// Menu-bar row on a 1920x1080 display, in AppKit coordinates.
    private let stripFrame = CGRect(x: 800, y: 1056, width: 320, height: 24)
    private let quartzMaxY: CGFloat = 1080

    private func window(
        owner: pid_t = 1234,
        layer: Int = 0,
        bounds: CGRect
    ) -> [String: Any] {
        [
            kCGWindowOwnerPID as String: Int(owner),
            kCGWindowLayer as String: layer,
            kCGWindowBounds as String: bounds.dictionaryRepresentation,
        ]
    }

    func testFullDisplayWindowCoversStrip() {
        let windows = [window(bounds: CGRect(x: 0, y: 0, width: 1920, height: 1080))]
        XCTAssertTrue(ScreenContext.windowCovers(stripFrame, windows: windows, quartzMaxY: quartzMaxY))
    }

    func testWindowBelowMenuBarDoesNotCoverStrip() {
        let windows = [window(bounds: CGRect(x: 0, y: 30, width: 1920, height: 1050))]
        XCTAssertFalse(ScreenContext.windowCovers(stripFrame, windows: windows, quartzMaxY: quartzMaxY))
    }

    func testSmallOverlapDoesNotCoverStrip() {
        // Covers the left 40pt of the 320pt strip: under half.
        let windows = [window(bounds: CGRect(x: 800, y: 0, width: 40, height: 30))]
        XCTAssertFalse(ScreenContext.windowCovers(stripFrame, windows: windows, quartzMaxY: quartzMaxY))
    }

    func testOwnWindowAndNonNormalLayersAreIgnored() {
        let covering = CGRect(x: 0, y: 0, width: 1920, height: 1080)
        let own = window(owner: ProcessInfo.processInfo.processIdentifier, bounds: covering)
        let panel = window(layer: 25, bounds: covering)
        XCTAssertFalse(
            ScreenContext.windowCovers(stripFrame, windows: [own, panel], quartzMaxY: quartzMaxY)
        )
    }

    /// 1920x1080 screen in AppKit coordinates.
    private let screenFrame = CGRect(x: 0, y: 0, width: 1920, height: 1080)

    func testPointerOnTopEdgeRevealsStrip() {
        XCTAssertTrue(
            ScreenContext.pointerRevealsStrip(
                screenFrame: screenFrame,
                pointer: CGPoint(x: 900, y: 1078)
            )
        )
        XCTAssertTrue(
            ScreenContext.pointerRevealsStrip(
                screenFrame: screenFrame,
                pointer: CGPoint(x: 900, y: 1080)
            )
        )
    }

    func testPointerBelowTopEdgeDoesNotRevealStrip() {
        XCTAssertFalse(
            ScreenContext.pointerRevealsStrip(
                screenFrame: screenFrame,
                pointer: CGPoint(x: 900, y: 1060)
            )
        )
    }

    func testPointerOnAnotherScreenDoesNotRevealStrip() {
        XCTAssertFalse(
            ScreenContext.pointerRevealsStrip(
                screenFrame: screenFrame,
                pointer: CGPoint(x: 2500, y: 1078)
            )
        )
    }

    func testPointerNeverRevealsWithoutScreenFrame() {
        XCTAssertFalse(
            ScreenContext.pointerRevealsStrip(
                screenFrame: .zero,
                pointer: CGPoint(x: 0, y: 0)
            )
        )
    }

    func testEmptyFrameNeverCovered() {
        let windows = [window(bounds: CGRect(x: 0, y: 0, width: 1920, height: 1080))]
        XCTAssertFalse(
            ScreenContext.windowCovers(.zero, windows: windows, quartzMaxY: quartzMaxY)
        )
    }
}
