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
}
