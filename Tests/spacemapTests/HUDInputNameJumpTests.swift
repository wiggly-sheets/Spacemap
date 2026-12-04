import XCTest
import CoreGraphics
@testable import spacemap

final class HUDInputNameJumpTests: HUDInputTestCase {
    /// Outside search a letter is never text: `w` stays Delete Space.
    func testBareLettersNeverStartANameJump() {
        let input = HUDInput(panel: nil)
        func event(_ key: CGKeyCode) -> CGEvent {
            CGEvent(keyboardEventSource: nil, virtualKey: key, keyDown: true)!
        }
        input.updateConfig(hudKeys: .default, jumpToSpaceEnabled: true)

        XCTAssertEqual(input.handleHUDKeyDown(event(4)), .command(.left),
                       "a bound letter still runs its HUD command")
        XCTAssertEqual(input.handleHUDKeyDown(event(2)), HUDKeyPress.none,
                       "an unbound letter passes through")
        XCTAssertEqual(input.handleHUDKeyDown(event(18)), .number(1),
                       "a digit still classifies as a number")
    }

    func testTypedLettersPassThroughWhenNameJumpIsOff() {
        let input = HUDInput(panel: nil)
        func event(_ key: CGKeyCode) -> CGEvent {
            CGEvent(keyboardEventSource: nil, virtualKey: key, keyDown: true)!
        }
        input.updateConfig(
            hudKeys: .default,
            jumpToSpaceEnabled: true,
            fuzzySpaceJumpEnabled: false,
            searchMode: .spaces
        )

        XCTAssertEqual(input.handleHUDKeyDown(event(2)), HUDKeyPress.none)
        XCTAssertEqual(input.handleHUDKeyDown(event(18)), .number(1))
    }

    func testNameMatchOutcomeRanksExactPrefixBeforeSubsequence() {
        let ranked = HUDInput.nameMatchOutcome(prefix: "wb", names: [1: "Wobble", 2: "Wb"])
        XCTAssertEqual(ranked.matches, [2, 1])
        XCTAssertFalse(ranked.mustWait, "one exact prefix decides the space")

        let tied = HUDInput.nameMatchOutcome(prefix: "w", names: [5: "Web", 2: "Wobble", 9: "   "])
        XCTAssertEqual(tied.matches, [2, 5], "prefix matches ascend by index; blank names never match")
        XCTAssertTrue(tied.mustWait, "two prefix matches leave room for a longer prefix")

        XCTAssertEqual(HUDInput.nameMatchOutcome(prefix: "Web", names: [3: " web "]).matches, [3],
                       "matching trims and ignores case")
        XCTAssertEqual(HUDInput.nameMatchOutcome(prefix: "zz", names: [1: "Web"]).matches, [])
    }

    func testUniqueNameMatchJumpsImmediately() {
        let input = makeTypingInput(names: [2: "Design", 3: "Web"])
        input.startSearchEntry()
        var jumped: [Int] = []
        var typed: [String] = []
        input.onFocusSpaceChanged = { jumped.append($0) }
        input.onTypedText = { if let text = $0?.text { typed.append(text) } }

        press(input, 2) // d

        waitUntil("unique match jumps") { jumped == [2] }
        XCTAssertEqual(typed.first, "d → Design", "feedback shows the matched name")
        input.stop()
    }

    func testRepeatedLetterKeyDownAddsNoLetterAndNoSecondJump() {
        let input = makeTypingInput(names: [1: "Design", 2: "Web"])
        input.startSearchEntry()
        var typed: [String?] = []
        var jumped: [Int] = []
        input.onFocusSpaceChanged = { jumped.append($0) }
        input.onTypedText = { typed.append($0?.text) }

        press(input, 2) // d: unique, jumps and clears the prefix
        waitUntil("the unique match jumps") { jumped == [1] }
        let repeatResult = press(input, 2, autorepeat: true)

        XCTAssertTrue(repeatResult == nil, "a repeated letter is consumed as a no-op")
        press(input, 14) // e: a fresh prefix, not a continuation of "d"
        waitUntil("the next letter starts a fresh prefix") { typed.last == "e" }
        XCTAssertEqual(jumped, [1], "a held key never re-fires the jump")
        input.stop()
    }

    func testAmbiguousPrefixCollectsUntilOneNameMatches() {
        let input = makeTypingInput(names: [1: "Wrench", 2: "Web"])
        input.startSearchEntry()
        var jumped: [Int] = []
        var typed: [String] = []
        input.onFocusSpaceChanged = { jumped.append($0) }
        input.onTypedText = { if let text = $0?.text { typed.append(text) } }

        press(input, 13) // w: shared by both names
        press(input, 14) // e: only Web is left

        waitUntil("the second letter resolves the prefix") { jumped == [2] }
        XCTAssertEqual(typed, ["w", "we → Web"])
        input.stop()
    }

    func testEscapeClearsAPendingPrefixAndLeavesSearch() {
        let input = makeTypingInput(names: [1: "Xcode", 2: "Xylophone"])
        input.startSearchEntry()
        var typed: [String?] = []
        input.onTypedText = { typed.append($0?.text) }

        press(input, 7) // x: ambiguous, waits
        waitUntil("prefix shown") { typed == ["x"] }
        press(input, HUDInput.escapeKeyCode)

        waitUntil("prefix cleared") { typed.last == .some(nil) }
        XCTAssertFalse(input.searchEntryActive)
        input.stop()
    }

    func testSubsequenceMatchJumps() {
        let input = makeTypingInput(names: [1: "Web Browser", 2: "Wrench"])
        input.startSearchEntry()
        var jumped: [Int] = []
        input.onFocusSpaceChanged = { jumped.append($0) }

        press(input, 13) // w
        press(input, 11) // b: in order inside "Web Browser", absent from "Wrench"

        waitUntil("subsequence match jumps") { jumped == [1] }
        input.stop()
    }

    func testNoNameMatchKeepsCollectingWithoutJumping() {
        let input = makeTypingInput(names: [1: "Web"])
        input.startSearchEntry()
        var jumped: [Int] = []
        var typed: [HUDTypedFeedback] = []
        input.onFocusSpaceChanged = { jumped.append($0) }
        input.onTypedText = { if let feedback = $0 { typed.append(feedback) } }

        press(input, 6) // z: no space name contains it
        press(input, 13) // w

        waitUntil("both letters reached the overlay") { typed.last?.text == "zw" }
        XCTAssertEqual(typed.last?.matches, false, "a prefix with no candidate is marked as a miss")
        XCTAssertEqual(jumped, [], "a prefix that matches nothing never jumps")
        input.stop()
    }

    func testNameForADeletedSpaceNeverMatches() {
        let input = makeTypingInput(names: [2: "Design"])
        input.startSearchEntry()
        var config = SpacemapConfig.default
        config.spaceNames = [2: "Design"]
        input.currentState = GridState(
            config: config,
            spaces: [],
            windows: [],
            displayBounds: .zero,
            focusedIndex: nil
        )
        var typed: [HUDTypedFeedback] = []
        var jumped: [Int] = []
        input.onTypedText = { if let feedback = $0 { typed.append(feedback) } }
        input.onFocusSpaceChanged = { jumped.append($0) }

        press(input, 2) // d: would uniquely match the stale name

        waitUntil("the stale name shows no match") { typed.last?.text == "d" }
        XCTAssertEqual(typed.last?.matches, false, "a stale name is a miss")
        XCTAssertEqual(jumped, [], "a stale name must not jump")
        input.stop()
    }

    func testAutoNamingModeMatchesTheLeftmostWindowApp() {
        var safari = YabaiWindow(
            id: 1, app: "Safari", space: 1,
            frame: .init(x: 0, y: 0, w: 10, h: 10),
            isHidden: false, isMinimized: false, subLayer: "normal"
        )
        safari.role = "AXWindow"
        safari.subrole = "AXStandardWindow"
        safari.isRootWindow = true
        let input = makeTypingInput(
            names: [1: "Typed"],
            windows: [safari],
            namingMode: .auto
        )
        input.startSearchEntry()
        var jumped: [Int] = []
        input.onFocusSpaceChanged = { jumped.append($0) }

        press(input, 1) // s: matches the derived "Safari", not the typed name

        waitUntil("the derived app name jumps") { jumped == [1] }
        input.stop()
    }

    func testFastBackspaceIsCapturedBeforeThePrefixIsApplied() {
        let input = makeTypingInput(names: [1: "Notes", 2: "Nexus"])
        input.startSearchEntry()
        var typed: [String?] = []
        input.onTypedText = { typed.append($0?.text) }

        let letterConsumed = press(input, 45) == nil // n: applied on a later main-queue turn
        let backspaceConsumed = press(input, HUDInput.backspaceKeyCode) == nil

        XCTAssertTrue(letterConsumed, "the letter is captured")
        XCTAssertTrue(backspaceConsumed, "the backspace after it is captured too")
        waitUntil("the prefix is applied then deleted") { typed == ["n", nil] }
        input.stop()
    }

    func testBackspaceDeletesTheLastTypedLetter() {
        let input = makeTypingInput(names: [1: "Web A", 2: "Web B"])
        input.startSearchEntry()
        var jumped: [Int] = []
        var typed: [String] = []
        input.onFocusSpaceChanged = { jumped.append($0) }
        input.onTypedText = { if let text = $0?.text { typed.append(text) } }

        press(input, 13) // w
        press(input, 14) // e
        waitUntil("both letters reached the overlay") { typed == ["w", "we"] }
        press(input, HUDInput.backspaceKeyCode)

        waitUntil("backspace repaints the shorter prefix") { typed == ["w", "we", "w"] }
        XCTAssertEqual(jumped, [])
        input.stop()
    }

    func testStopClearsTheTypedPrefix() {
        let input = makeTypingInput(names: [1: "Wrench", 2: "Web"])
        input.startSearchEntry()
        var typed: [String?] = []
        input.onTypedText = { typed.append($0?.text) }

        press(input, 13)
        waitUntil("prefix shown") { typed == ["w"] }
        input.stop()

        XCTAssertEqual(typed.last, .some(nil), "a hide must leave no prefix behind")
    }
}
