import AppKit
import CoreGraphics
import XCTest
@testable import spacemap

final class HUDPresenterTests: XCTestCase {
    private struct Rig {
        let presenter: HUDPresenter
        let display: HUDDisplay
        let input: HUDInput
        let yabai: MockYabaiService
        let coordinator: GridStateCoordinator
    }

    private func makeRig() -> Rig {
        let yabai = MockYabaiService()
        let display = HUDDisplay(yabaiService: yabai, themeStore: makeTemporaryThemeStore())
        display.screenFramesOverride = [CGRect(x: 0, y: 0, width: 1440, height: 900)]
        let input = HUDInput(panel: nil)
        let coordinator = GridStateCoordinator(config: .default, yabaiService: yabai)
        let presenter = HUDPresenter(
            display: display,
            input: input,
            coordinator: coordinator,
            yabaiService: yabai
        )
        // A real Mission Control shield is not this test's subject.
        presenter.isMissionControlActive = { false }
        return Rig(
            presenter: presenter,
            display: display,
            input: input,
            yabai: yabai,
            coordinator: coordinator
        )
    }

    func testShowRendersAndHideClearsThePresentation() {
        let rig = makeRig()

        rig.presenter.show(config: .default)

        XCTAssertTrue(rig.presenter.isVisible)
        waitUntil("first render") {
            rig.display.renderedState != nil && rig.presenter.state != nil
        }

        rig.presenter.hide()

        XCTAssertFalse(rig.presenter.isVisible)
        XCTAssertNil(rig.presenter.state)
        XCTAssertNil(rig.display.renderedState, "hide must drop the rendered state")
    }

    private func gridState(focusedIndex: Int) -> GridState {
        GridState(
            config: .default,
            spaces: [
                YabaiSpace(
                    id: focusedIndex, index: focusedIndex, display: 1,
                    hasFocus: true, isVisible: true, label: nil
                )
            ],
            windows: [],
            displayBounds: CGRect(x: 0, y: 0, width: 1440, height: 900),
            focusedIndex: focusedIndex
        )
    }

    func testShowPaintsTheFetchResultNotTheCachedGrid() {
        let rig = makeRig()
        rig.yabai.buildGridStateResult = gridState(focusedIndex: 1)
        let cached = expectation(description: "cached state")
        rig.coordinator.fetch { cached.fulfill() }
        wait(for: [cached], timeout: 2)
        XCTAssertEqual(rig.coordinator.state?.focusedIndex, 1)

        // Hold the show fetch so the cached grid is the only state available
        // at the moment show() runs.
        rig.yabai.runsYabaiQueueImmediately = false
        rig.yabai.buildGridStateResult = gridState(focusedIndex: 3)
        rig.presenter.show(config: .default)
        defer { rig.presenter.hide() }

        XCTAssertNil(rig.display.renderedState,
            "show must not paint the cached grid before the fetch lands")

        rig.yabai.performPendingYabaiQueueBlocks()
        waitUntil("fresh grid painted") {
            rig.display.renderedState?.focusedIndex == 3
        }
    }

    func testShowFallsBackToTheCachedGridWhenTheFetchStalls() {
        let rig = makeRig()
        rig.yabai.buildGridStateResult = gridState(focusedIndex: 1)
        let cached = expectation(description: "cached state")
        rig.coordinator.fetch { cached.fulfill() }
        wait(for: [cached], timeout: 2)

        rig.presenter.firstPaintFallbackDelay = 0.01
        rig.yabai.runsYabaiQueueImmediately = false
        rig.presenter.show(config: .default)
        defer { rig.presenter.hide() }

        waitUntil("fallback paint") {
            rig.display.renderedState?.focusedIndex == 1
        }
    }

    func testMissionControlBlocksShowAndHidesAVisibleHUD() {
        let rig = makeRig()
        rig.presenter.isMissionControlActive = { true }

        rig.presenter.show(config: .default)
        XCTAssertFalse(rig.presenter.isVisible,
            "the HUD must not open into the Mission Control snapshot")

        rig.presenter.isMissionControlActive = { false }
        rig.presenter.show(config: .default)
        waitUntil("first render") { rig.presenter.state != nil }

        rig.presenter.isMissionControlActive = { true }
        rig.presenter.pollMissionControl()

        XCTAssertFalse(rig.presenter.isVisible, "an open HUD must hide in Mission Control")
    }

    func testCommandResultLandsOnlyOnThePresentationThatStartedIt() {
        let rig = makeRig()
        rig.presenter.show(config: .default)
        waitUntil("first render") { rig.presenter.state != nil }
        let stale = rig.presenter.currentPresentation()

        rig.presenter.hide()
        let buildsAfterHide = rig.yabai.buildGridStateCallCount

        rig.presenter.complete(stale, notice: "Space 4 Created")

        XCTAssertEqual(rig.yabai.buildGridStateCallCount, buildsAfterHide,
            "a result from a closed presentation must be dropped")

        rig.presenter.show(config: .default)
        waitUntil("second render") { rig.presenter.state != nil }
        let current = rig.presenter.currentPresentation()
        let buildsBeforeComplete = rig.yabai.buildGridStateCallCount

        rig.presenter.complete(current)

        waitUntil("current result refreshes") {
            rig.yabai.buildGridStateCallCount > buildsBeforeComplete
        }
    }

    func testAutoHideSuppressionAndPinKeepTheTimerDisarmed() {
        let rig = makeRig()
        rig.presenter.show(config: .default)
        rig.presenter.autoHideTimeout = 30
        rig.presenter.resetAutoHideTimer()
        XCTAssertTrue(rig.presenter.isAutoHideScheduled)

        rig.presenter.setAutoHideSuppressed(true)
        XCTAssertFalse(rig.presenter.isAutoHideScheduled,
            "a window drag must invalidate the pending auto-hide")

        rig.presenter.setAutoHideSuppressed(false)
        XCTAssertTrue(rig.presenter.isAutoHideScheduled)

        rig.presenter.isPinned = true
        rig.presenter.resetAutoHideTimer()
        XCTAssertFalse(rig.presenter.isAutoHideScheduled, "a pinned HUD never arms auto-hide")

        rig.presenter.isPinned = false
        rig.presenter.hide()
        XCTAssertFalse(rig.presenter.isAutoHideScheduled)
    }

    func testPanelDragDisarmsAndRearmsAutoHide() {
        let rig = makeRig()
        rig.presenter.show(config: .default)
        rig.presenter.autoHideTimeout = 30
        rig.presenter.resetAutoHideTimer()
        XCTAssertTrue(rig.presenter.isAutoHideScheduled)

        rig.input.beginPanelDrag(start: .zero, panelOrigin: .zero)
        XCTAssertTrue(rig.input.panelDragActive)
        XCTAssertFalse(rig.presenter.isAutoHideScheduled,
            "an armed auto-hide timer must be invalidated on mouse down")

        XCTAssertFalse(rig.input.endPanelDrag())
        XCTAssertFalse(rig.input.panelDragActive)
        XCTAssertTrue(rig.presenter.isAutoHideScheduled,
            "auto-hide re-arms once the panel drag ends")
        rig.presenter.hide()
    }

    func testHideResetsSuppressionSoTheNextShowArmsAutoHide() {
        let rig = makeRig()
        rig.presenter.show(config: .default)
        rig.presenter.setAutoHideSuppressed(true)
        XCTAssertFalse(rig.presenter.isAutoHideScheduled)

        rig.presenter.hide()
        rig.presenter.show(config: .default)

        XCTAssertTrue(rig.presenter.isAutoHideScheduled,
            "a hide must clear suppression so the next presentation arms auto-hide")
        rig.presenter.hide()
    }

    func testAutoHideTimerHidesTheHUD() {
        let rig = makeRig()
        rig.presenter.show(config: .default)
        rig.presenter.autoHideTimeout = 0.05

        rig.presenter.resetAutoHideTimer()

        waitUntil("auto-hide fires") { !rig.presenter.isVisible }
    }

    private func waitUntil(
        _ message: String,
        timeout: TimeInterval = 2,
        file: StaticString = #filePath,
        line: UInt = #line,
        condition: () -> Bool
    ) {
        let deadline = Date().addingTimeInterval(timeout)
        while !condition() && Date() < deadline {
            RunLoop.current.run(until: Date().addingTimeInterval(0.01))
        }
        XCTAssertTrue(condition(), "Timed out waiting for \(message)", file: file, line: line)
    }
}
