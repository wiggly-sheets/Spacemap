import XCTest
import CoreGraphics
@testable import spacemap

final class HUDInputNumberJumpTests: HUDInputTestCase {
    func testNumberKeysSupportMainKeyboardAndKeypad() {
        XCTAssertEqual(HUDInput.numberFromKeyCode(keyCode: 18, flags: []), 1)
        XCTAssertEqual(HUDInput.numberFromKeyCode(keyCode: 29, flags: []), 0)
        XCTAssertEqual(HUDInput.numberFromKeyCode(keyCode: 92, flags: []), 9)
        XCTAssertNil(HUDInput.numberFromKeyCode(keyCode: 18, flags: .maskCommand))
    }

    func testRepeatedDigitReplacesInsteadOfAppending() {
        let indices = [1, 2, 4, 10]
        XCTAssertEqual(HUDInput.appendedNumber("4", to: "", indices: indices), "4")
        XCTAssertEqual(HUDInput.appendedNumber("4", to: "4", indices: indices), "4")
        XCTAssertEqual(HUDInput.appendedNumber("0", to: "1", indices: indices), "10")
        // 3 is neither a space nor a prefix, so it starts a fresh entry.
        XCTAssertEqual(HUDInput.appendedNumber("3", to: "1", indices: indices), "3")
    }

    func testNumberOutcomeWaitsOnlyWhileALongerSpaceCouldMatch() {
        // Spaces 1...9: a single digit resolves at once.
        XCTAssertEqual(HUDInput.numberOutcome(pending: "3", indices: Array(1...9))?.mustWait, false)
        // Space 10 exists, so "1" must wait for a possible "10".
        XCTAssertEqual(
            HUDInput.numberOutcome(pending: "1", indices: Array(1...12))?.mustWait,
            true
        )
        XCTAssertEqual(
            HUDInput.numberOutcome(pending: "10", indices: Array(1...12))?.number,
            10
        )
        XCTAssertEqual(
            HUDInput.numberOutcome(pending: "10", indices: Array(1...12))?.exists,
            true
        )
        XCTAssertEqual(
            HUDInput.numberOutcome(pending: "42", indices: Array(1...12))?.exists,
            false
        )
        XCTAssertNil(HUDInput.numberOutcome(pending: "x", indices: Array(1...12)))
    }

    func testDigitsInsideSearchAreQueryTextNotJumps() {
        let input = makeTypingInput(names: [1: "Web", 2: "Wrench"])
        input.startSearchEntry()
        var numbers: [Int] = []
        input.onNumberEntry = { if let feedback = $0 { numbers.append(feedback.number) } }

        press(input, 13) // w
        press(input, 18) // 1: inside search this is text, not a space jump

        waitUntil("both characters are in the query") { input.pendingLetters == "w1" }
        XCTAssertEqual(numbers, [], "search digits never become a space number")
        input.stop()
    }

    /// The two typed readouts share one overlay, so the second one must clear
    /// the first even while it is still inside its hold window.
    func testATypedReadoutReplacesTheOtherEvenDuringAHold() {
        let state = HUDNumberState()

        state.updateTypedText(HUDTypedFeedback(text: "w → Web", matches: true))
        state.update(HUDNumberFeedback(number: 1, exists: true))

        XCTAssertNil(state.typedText, "a digit ends a held letter readout")
        XCTAssertEqual(state.feedback?.number, 1)

        state.updateTypedText(HUDTypedFeedback(text: "w", matches: true))

        XCTAssertNil(state.feedback, "a letter ends a held digit readout")
        XCTAssertEqual(state.typedText, HUDTypedFeedback(text: "w", matches: true))
    }

    func testAJumpPastTheLastSpaceCreatesTheGapWhenEnabled() {
        let input = makeTypingInput(names: [1: "One"], createsMissingSpaces: true)
        let yabai = MockYabaiService()
        input.yabaiService = yabai

        press(input, 23) // 5, one past the eight-space default? 5 is missing here
        waitUntil("spaces created") { yabai.createSpacesCallCount == 1 }
        XCTAssertEqual(yabai.lastCreatedSpaceCount, 4, "spaces 2...5 are missing")
        waitUntil("target focused") { yabai.focusSpaceAsyncCallCount == 1 }
        input.stop()
    }

    func testAJumpPastTheLastSpaceDoesNothingWhenDisabled() {
        let input = makeTypingInput(names: [1: "One"])
        let yabai = MockYabaiService()
        input.yabaiService = yabai

        press(input, 23) // 5
        RunLoop.current.run(until: Date().addingTimeInterval(0.7))
        XCTAssertEqual(yabai.createSpacesCallCount, 0)
        XCTAssertEqual(yabai.focusSpaceAsyncCallCount, 0)
        input.stop()
    }

}
