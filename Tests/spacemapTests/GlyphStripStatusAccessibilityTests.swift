import XCTest
import AppKit
@testable import spacemap

final class GlyphStripStatusAccessibilityTests: XCTestCase {

    /// The view holds its controller weakly, so callers must keep the
    /// returned controller alive for the test's duration.
    private func makeStatusView(
        segments: [GlyphStrip.Segment],
        focused: Int?,
        yabai: MockYabaiService
    ) -> (GlyphStripStatusView, GlyphStripPanelController) {
        _ = NSApplication.shared
        let controller = GlyphStripPanelController(
            yabaiService: yabai,
            themeStore: makeTemporaryThemeStore()
        )
        controller.segments = segments
        controller.focusedSpaceIndex = focused
        return (GlyphStripStatusView(controller: controller), controller)
    }

    private var sampleSegments: [GlyphStrip.Segment] {
        [
            .init(spaceIndex: 1, runs: [.index("1"), .app("Safari")]),
            .init(spaceIndex: nil, runs: [.separator]),
            .init(spaceIndex: 2, runs: [.index("2"), .placeholder]),
            .init(spaceIndex: nil, runs: [.add]),
        ]
    }

    func testChildrenMirrorPanelLabelsRolesAndParent() throws {
        let (view, controller) = makeStatusView(segments: sampleSegments, focused: 1, yabai: MockYabaiService())

        XCTAssertTrue(view.isAccessibilityElement(),
                      "the status view is the AX group element, like the panel glyphs view")
        XCTAssertEqual(view.accessibilityRole(), .group)

        let children = try XCTUnwrap(
            view.accessibilityChildren() as? [GlyphStripAccessibilityElement]
        )
        XCTAssertEqual(children.map(\.kind), [.space(1), .separator, .space(2), .add])
        XCTAssertEqual(children.map { $0.accessibilityLabel() }, [
            "Space 1, Safari, Current space",
            "Display separator",
            "Space 2, Empty",
            "Add space",
        ])
        XCTAssertEqual(children.map { $0.accessibilityRole() }, [.button, .staticText, .button, .button])
        XCTAssertTrue(controller === view.controller)
    }

    func testPressRunsLeftClickCommandWithoutDrag() {
        let yabai = MockYabaiService()
        let (view, controller) = makeStatusView(segments: sampleSegments, focused: 1, yabai: yabai)
        let children = view.accessibilityChildren() as? [GlyphStripAccessibilityElement]

        XCTAssertTrue(children?[2].accessibilityPerformPress() ?? false)
        XCTAssertEqual(yabai.focusSpaceAsyncCallCount, 1,
                       "pressing a space segment focuses it, like a left click")
        XCTAssertEqual(yabai.lastFocusSpaceAsyncIndex, 2,
                       "press must target the bound space, not a neighbouring segment")

        XCTAssertEqual(children?[1].accessibilityActionNames(), [],
                       "the separator offers no press action, like a mouse click on it")
        XCTAssertFalse(children?[1].accessibilityPerformPress() ?? true)
        XCTAssertEqual(yabai.focusSpaceAsyncCallCount, 1)
        XCTAssertEqual(yabai.createSpaceCallCount, 0)

        XCTAssertTrue(children?[3].accessibilityPerformPress() ?? false)
        XCTAssertEqual(yabai.createSpaceCallCount, 1,
                       "pressing the add segment creates a space, like a left click")
        XCTAssertTrue(controller === view.controller)
    }

    func testPressAfterRebuildUsesBoundSpaceNotPosition() {
        let yabai = MockYabaiService()
        let (view, controller) = makeStatusView(segments: sampleSegments, focused: 1, yabai: yabai)
        let children = view.accessibilityChildren() as? [GlyphStripAccessibilityElement]

        // Space 1 is destroyed elsewhere: every later segment shifts left.
        controller.segments = [
            .init(spaceIndex: 2, runs: [.index("2"), .placeholder]),
            .init(spaceIndex: nil, runs: [.add]),
        ]

        // The element bound to space 2 sat at position 2, which no longer
        // holds that space; identity, not position, must win.
        XCTAssertTrue(children?[2].accessibilityPerformPress() ?? false)
        XCTAssertEqual(yabai.lastFocusSpaceAsyncIndex, 2)
        XCTAssertEqual(yabai.createSpaceCallCount, 0,
                       "a shifted space press must not fall through to the add segment")

        // The element bound to the destroyed space 1 must drop its press.
        XCTAssertFalse(children?[0].accessibilityPerformPress() ?? true)
        XCTAssertEqual(yabai.focusSpaceAsyncCallCount, 1)
        XCTAssertTrue(controller === view.controller)
    }

    func testNoControllerAndZeroSegmentsExposeNoChildren() {
        let (view, controller) = makeStatusView(segments: sampleSegments, focused: 1, yabai: MockYabaiService())
        view.controller = nil
        XCTAssertNil(view.accessibilityChildren())
        XCTAssertNil(view.controller)
        _ = controller // keep the weak controller's owner alive until here

        let (empty, emptyController) = makeStatusView(segments: [], focused: nil, yabai: MockYabaiService())
        XCTAssertEqual(empty.accessibilityChildren()?.count, 0)
        XCTAssertTrue(emptyController === empty.controller)
    }
}