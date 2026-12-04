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
}
