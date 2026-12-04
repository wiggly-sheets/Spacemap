import XCTest
import CoreGraphics
@testable import spacemap

final class HUDInputSearchEntryTests: HUDInputTestCase {
    func testSlashTypesInsteadOfRunningBoundCommands() {
        let input = makeTypingInput(names: [1: "Wrench", 2: "Web"])
        let delegate = RecordingHUDInputDelegate()
        input.delegate = delegate
        input.updateConfig(
            hudKeys: HUDKeyBindings.default,
            jumpToSpaceEnabled: true,
            fuzzySpaceJumpEnabled: true,
            searchMode: .spaces
        )

        press(input, 44) // /
        waitUntil("search mode arms") { input.searchEntryActive }
        press(input, 13) // w would delete a space outside search mode
        RunLoop.current.run(until: Date().addingTimeInterval(0.2))

        XCTAssertTrue(delegate.commands.isEmpty, "a typed letter must not run its command")
        XCTAssertEqual(input.pendingLetters, "w")
        press(input, 53) // escape
        waitUntil("escape leaves search") { !input.searchEntryActive }
        input.stop()
    }

    func testArrowRefusesADrawnPlaceholderCell() {
        let input = makeTypingInput(names: [1: "One", 2: "Two", 4: "Four"])
        let yabai = MockYabaiService()
        input.yabaiService = yabai
        input.lastFocusedSpaceIndex = 3

        input.navigate(direction: .down)

        XCTAssertEqual(yabai.focusSpaceAsyncCallCount, 0, "cell 6 is a placeholder, not a space")
        input.stop()
    }

    func testSearchKeyFollowsTheBindingAndAcceptsShiftSlash() {
        let input = makeTypingInput(names: [1: "One"])
        input.updateConfig(
            hudKeys: HUDKeyBindings.default,
            jumpToSpaceEnabled: true,
            fuzzySpaceJumpEnabled: true,
            searchMode: .spaces
        )

        press(input, 44, flags: .maskShift) // "/" arrives shifted on most layouts
        waitUntil("shift slash opens search") { input.searchEntryActive }
        press(input, 44, flags: .maskShift)
        waitUntil("shift slash closes search") { !input.searchEntryActive }

        input.updateConfig(
            hudKeys: HUDKeyBindings([.searchWindows: [Hotkey.parseHotkey("cmd+f")!]]),
            jumpToSpaceEnabled: true,
            fuzzySpaceJumpEnabled: true,
            searchMode: .spaces
        )
        press(input, 3, flags: .maskCommand)
        waitUntil("the custom binding opens search") { input.searchEntryActive }
        input.stop()
    }

    func testArrowCreatesAPlaceholderCellWhenAllowed() {
        let input = makeTypingInput(names: [1: "One"], createsMissingSpaces: true)
        let yabai = MockYabaiService()
        input.yabaiService = yabai
        input.lastFocusedSpaceIndex = 1

        input.navigate(direction: .right)
        waitUntil("space 2 is created") { yabai.focusSpaceAsyncCallCount == 1 }

        XCTAssertEqual(yabai.createSpacesCallCount, 1)
        XCTAssertEqual(yabai.lastCreatedSpaceCount, 1)
        input.stop()
    }

    func testAUniqueSpaceNameWinsOverAWindowMatch() {
        let window = YabaiWindow(
            id: 42,
            app: "Safari",
            title: "Web",
            space: 2,
            frame: .init(x: 0, y: 0, w: 800, h: 600),
            isHidden: false,
            isMinimized: false,
            subLayer: "normal",
            role: "AXWindow",
            subrole: "AXStandardWindow",
            isRootWindow: true
        )
        let input = makeTypingInput(names: [1: "Web"], windows: [window], searchMode: .smart)
        let yabai = MockYabaiService()
        input.yabaiService = yabai
        input.startSearchEntry()
        XCTAssertEqual(input.searchMode, .smart)
        XCTAssertTrue(input.searchEntryActive)
        XCTAssertEqual(input.spaceNames, [1: "Web"])

        XCTAssertEqual(
            HUDInput.nameMatchOutcome(prefix: "web", names: input.spaceNames).matches,
            [1]
        )
        input.handleLetterEntry("w")
        waitUntil("the name jump runs") { yabai.focusSpaceAsyncCallCount == 1 }

        XCTAssertTrue(input.pendingWindowMatches.isEmpty, "a unique name takes the query")
        input.stop()
    }

    func testWindowSearchUsesTheTitleYabaiReports() {
        let window = YabaiWindow(
            id: 132743,
            app: "Yab",
            title: "Swift (programming language) - Wikipedia",
            space: 5,
            frame: .init(x: 0, y: 0, w: 800, h: 600),
            isHidden: false,
            isMinimized: false,
            subLayer: "normal",
            role: "AXWindow",
            subrole: "AXStandardWindow",
            isRootWindow: true
        )
        let input = makeTypingInput(names: [1: "One"], windows: [window], searchMode: .windows)

        XCTAssertTrue(input.updateWindowMatches("wikipedia"))
        XCTAssertEqual(input.pendingWindowMatches, [132743])
        XCTAssertEqual(input.pendingWindowLabels[132743], "Yab — Swift (programming language) - Wikipedia")
        input.stop()
    }

    func testSearchKeepsOnlyTheBestEightMatches() {
        let windows = (0..<12).map { index in
            YabaiWindow(
                id: 100 + index,
                app: "Safari",
                title: "Page \(index)",
                space: 1,
                frame: .init(x: 0, y: 0, w: 800, h: 600),
                isHidden: false,
                isMinimized: false,
                subLayer: "normal",
                role: "AXWindow",
                subrole: "AXStandardWindow",
                isRootWindow: true
            )
        }
        let input = makeTypingInput(names: [1: "One"], windows: windows, searchMode: .windows)

        XCTAssertTrue(input.updateWindowMatches("page"))
        XCTAssertEqual(input.pendingWindowMatches.count, 8)
        input.stop()
    }

    func testSearchSwitchesMapOntoTheMode() {
        XCTAssertEqual(HUDSearchMode.mode(spaceNames: true, windows: true), .smart)
        XCTAssertEqual(HUDSearchMode.mode(spaceNames: true, windows: false), .spaces)
        XCTAssertEqual(HUDSearchMode.mode(spaceNames: false, windows: true), .windows)
        XCTAssertEqual(HUDSearchMode.mode(spaceNames: false, windows: false), .off)
        XCTAssertTrue(HUDSearchMode.smart.searchesSpaceNames)
        XCTAssertTrue(HUDSearchMode.smart.searchesWindows)
        XCTAssertFalse(HUDSearchMode.off.searchesSpaceNames)
        XCTAssertFalse(HUDSearchMode.off.searchesWindows)
    }

    func testSearchKeyDoesNothingWhenBothSwitchesAreOff() {
        let input = makeTypingInput(names: [1: "One"], searchMode: .off)
        input.updateConfig(
            hudKeys: HUDKeyBindings.default,
            jumpToSpaceEnabled: true,
            fuzzySpaceJumpEnabled: false,
            searchMode: .off
        )

        press(input, 44)
        RunLoop.current.run(until: Date().addingTimeInterval(0.1))

        XCTAssertFalse(input.searchEntryActive)
        input.stop()
    }

    func testNumberJumpPastMaxSpacesCreatesTheGap() {
        let input = makeTypingInput(names: [1: "One"], createsMissingSpaces: true)
        let yabai = MockYabaiService()
        input.yabaiService = yabai

        press(input, 25) // 9: past the default Max Spaces of 8
        waitUntil("space 9 exists") { yabai.focusSpaceAsyncCallCount == 1 }

        XCTAssertEqual(yabai.lastCreatedSpaceCount, 8)
        input.stop()
    }
}
