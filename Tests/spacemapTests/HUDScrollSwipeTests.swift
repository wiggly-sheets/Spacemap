import XCTest
@testable import spacemap

final class HUDScrollSwipeTests: XCTestCase {
    func testAccumulatesUntilTheThresholdThenFiresOnce() {
        var swipe = HUDScrollSwipe(triggerDistance: 30)
        XCTAssertNil(swipe.feed(delta: 10, at: 0))
        XCTAssertNil(swipe.feed(delta: 10, at: 0.01))
        XCTAssertEqual(swipe.feed(delta: 10, at: 0.02), 1)
        XCTAssertNil(swipe.feed(delta: 5, at: 0.03), "firing resets the accumulator")
    }

    func testReversalStartsOver() {
        var swipe = HUDScrollSwipe(triggerDistance: 30)
        XCTAssertNil(swipe.feed(delta: 20, at: 0))
        XCTAssertNil(swipe.feed(delta: -20, at: 0.01))
        XCTAssertEqual(swipe.feed(delta: -20, at: 0.02), -1)
    }

    func testAPauseResetsTheAccumulator() {
        var swipe = HUDScrollSwipe(triggerDistance: 30, resetInterval: 0.2)
        XCTAssertNil(swipe.feed(delta: 20, at: 0))
        XCTAssertNil(swipe.feed(delta: 20, at: 0.5))
        XCTAssertEqual(swipe.feed(delta: 20, at: 0.51), 1)
    }

    func testMomentumSizedDeltasStillNeedTheFullDistance() {
        var swipe = HUDScrollSwipe(triggerDistance: 55)
        XCTAssertNil(swipe.feed(delta: 54, at: 0))
        XCTAssertEqual(swipe.feed(delta: 2, at: 0.01), 1)
    }

    func testSensitivityNeedsLessTravelAsItRises() {
        XCTAssertGreaterThan(HUDGestureSensitivity.low.triggerDistance, HUDGestureSensitivity.medium.triggerDistance)
        XCTAssertGreaterThan(HUDGestureSensitivity.medium.triggerDistance, HUDGestureSensitivity.high.triggerDistance)
        XCTAssertEqual(HUDGestureSensitivity.medium.triggerDistance, 55)
        var gentle = HUDScrollSwipe(triggerDistance: HUDGestureSensitivity.low.triggerDistance)
        XCTAssertNil(gentle.feed(delta: 60, at: 0), "low sensitivity ignores a short swipe")
        var eager = HUDScrollSwipe(triggerDistance: HUDGestureSensitivity.high.triggerDistance)
        XCTAssertEqual(eager.feed(delta: 60, at: 0), 1, "high sensitivity fires on the same swipe")
    }

    func testFingerDeltaFollowsSystemScrollingThenTheUserInvert() {
        // Natural scrolling reports the opposite sign: undo it so a rightward
        // finger swipe always stays positive.
        XCTAssertEqual(HUDGestureMonitor.fingerDelta(12, invertedFromDevice: true, invert: false), -12)
        XCTAssertEqual(HUDGestureMonitor.fingerDelta(12, invertedFromDevice: false, invert: false), 12)
        // The user invert flips either way.
        XCTAssertEqual(HUDGestureMonitor.fingerDelta(12, invertedFromDevice: true, invert: true), 12)
        XCTAssertEqual(HUDGestureMonitor.fingerDelta(12, invertedFromDevice: false, invert: true), -12)
    }
}
