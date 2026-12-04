import XCTest
import CoreGraphics
@testable import spacemap

final class HUDWindowSearchTests: HUDInputTestCase {
    private func window(id: Int, app: String, space: Int) -> YabaiWindow {
        YabaiWindow(
            id: id,
            app: app,
            space: space,
            frame: .init(x: 0, y: 0, w: 100, h: 100),
            isHidden: false,
            isMinimized: false,
            subLayer: "normal",
            role: "AXWindow",
            subrole: "AXStandardWindow",
            isRootWindow: true
        )
    }

    func testMatchesAppAndTitleIgnoringCase() {
        XCTAssertTrue(HUDWindowSearch.matches(query: "safari", app: "Safari", title: nil))
        XCTAssertTrue(HUDWindowSearch.matches(query: "SAF", app: "Safari", title: nil))
        XCTAssertTrue(HUDWindowSearch.matches(query: "docs", app: "Safari", title: "Release Docs"))
        XCTAssertFalse(HUDWindowSearch.matches(query: "mail", app: "Safari", title: "Release Docs"))
        XCTAssertFalse(HUDWindowSearch.matches(query: "", app: "Safari", title: "Release Docs"))
    }

    func testWindowMatchesDimSpacesAndFocusTheSelection() throws {
        let input = makeTypingInput(
            names: [1: "Web", 3: "Code"],
            windows: [
                window(id: 11, app: "Safari", space: 1),
                window(id: 22, app: "Xcode", space: 3)
            ],
            searchMode: .smart
        )
        let yabai = MockYabaiService()
        input.yabaiService = yabai
        var dimmed: Set<Int>?
        input.onMatchingSpacesChanged = { dimmed = $0 }

        XCTAssertTrue(input.updateWindowMatches("xco"))
        XCTAssertEqual(dimmed, [3], "only the space holding the match is dimmed in")
        XCTAssertEqual(input.pendingWindowMatches, [22])

        input.confirmWindowMatch()

        XCTAssertEqual(yabai.lastFocusedWindowID, 22)
        XCTAssertTrue(input.pendingWindowMatches.isEmpty)
    }

    func testSteppingWrapsAcrossWindowMatches() {
        let input = makeTypingInput(
            names: [1: "Web", 3: "Code"],
            windows: [
                window(id: 11, app: "Safari", space: 1),
                window(id: 22, app: "Safari Helper", space: 3)
            ],
            searchMode: .windows
        )
        XCTAssertTrue(input.updateWindowMatches("safari"))
        XCTAssertEqual(input.pendingWindowMatches, [11, 22])

        input.stepWindowMatch(1)
        XCTAssertEqual(input.pendingWindowCursor, 1)
        input.stepWindowMatch(1)
        XCTAssertEqual(input.pendingWindowCursor, 0)
        input.stepWindowMatch(-1)
        XCTAssertEqual(input.pendingWindowCursor, 1)
    }

    func testReturnAndArrowsDriveTheWindowSelection() {
        let input = makeTypingInput(
            names: [1: "Web", 3: "Code"],
            windows: [
                window(id: 11, app: "Safari", space: 1),
                window(id: 22, app: "Safari Helper", space: 3)
            ],
            searchMode: .windows
        )
        XCTAssertTrue(input.updateWindowMatches("safari"))
        func event(_ key: CGKeyCode) -> CGEvent {
            CGEvent(keyboardEventSource: nil, virtualKey: key, keyDown: true)!
        }

        XCTAssertEqual(input.handleHUDKeyDown(event(36)), .windowConfirm)
        XCTAssertEqual(input.handleHUDKeyDown(event(124)), .windowStep(1))
        XCTAssertEqual(input.handleHUDKeyDown(event(123)), .windowStep(-1))

        input.clearWindowMatches()
        XCTAssertEqual(input.handleHUDKeyDown(event(36)), HUDKeyPress.none,
                       "with no window selected Return falls back to the key map")
    }

    func testNoWindowMatchClearsSelection() {
        let input = makeTypingInput(
            names: [1: "Web"],
            windows: [window(id: 11, app: "Safari", space: 1)],
            searchMode: .windows
        )
        var dimmed: Set<Int>?
        input.onMatchingSpacesChanged = { dimmed = $0 }

        XCTAssertFalse(input.updateWindowMatches("nothing"))
        XCTAssertTrue(input.pendingWindowMatches.isEmpty)
        XCTAssertNil(dimmed)
    }
}
