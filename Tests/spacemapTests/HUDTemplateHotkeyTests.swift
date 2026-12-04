import XCTest
import CoreGraphics
@testable import spacemap

final class HUDTemplateHotkeyTests: HUDInputTestCase {
    private func keyPress(_ input: HUDInput, keyCode: CGKeyCode, flags: CGEventFlags) -> HUDKeyPress? {
        guard let event = CGEvent(keyboardEventSource: nil, virtualKey: keyCode, keyDown: true) else {
            XCTFail("could not build a key event")
            return nil
        }
        event.flags = flags
        return input.handleHUDKeyDown(event)
    }

    func testTemplateHotkeyReturnsItsTemplate() {
        let input = makeTypingInput(
            names: [:],
            spaceTemplates: ["Work": SpaceTemplate(layout: .bsp, hotkey: "ctrl+9", pins: [])]
        )
        XCTAssertEqual(keyPress(input, keyCode: 25, flags: .maskControl), .template("Work"))
        XCTAssertNotEqual(keyPress(input, keyCode: 25, flags: []), .template("Work"))
    }

    func testInvalidTemplateHotkeyIsIgnored() {
        let input = makeTypingInput(
            names: [:],
            spaceTemplates: ["Broken": SpaceTemplate(layout: .bsp, hotkey: "nope+key", pins: [])]
        )
        XCTAssertTrue(input.templateHotkeys.isEmpty)
        XCTAssertNotEqual(keyPress(input, keyCode: 25, flags: .maskControl), .template("Broken"))
    }
}
