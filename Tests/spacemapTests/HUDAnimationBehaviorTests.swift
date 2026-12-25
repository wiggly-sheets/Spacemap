import XCTest
@testable import spacemap

final class HUDAnimationBehaviorTests: XCTestCase {
    func testSpeedScalesTheDurationInOrder() {
        let style = HUDAnimationStyle.natural
        XCTAssertEqual(style.duration(speed: .regular), style.duration(speed: .fast) / HUDAnimationSpeed.fast.multiplier, accuracy: 0.0001)
        XCTAssertLessThan(style.duration(speed: .veryFast), style.duration(speed: .fast))
        XCTAssertLessThan(style.duration(speed: .fast), style.duration(speed: .regular))
        XCTAssertLessThan(style.duration(speed: .regular), style.duration(speed: .slow))
        XCTAssertLessThan(style.duration(speed: .slow), style.duration(speed: .verySlow))
    }

    func testSpaceTransitionOffersFadeSlideAndNone() {
        XCTAssertEqual(HUDSpaceTransition.allCases, [.fade, .slide, .none])
        XCTAssertEqual(HUDSpaceTransition.allCases.map(\.label), ["Fade", "Slide", "None"])
    }

    func testOnlyScalingEntrancesScaleTheContent() {
        XCTAssertEqual(HUDEntranceStyle.scale.contentScale, 0.85)
        XCTAssertEqual(HUDEntranceStyle.grow.contentScale, 0.55)
        XCTAssertEqual(HUDEntranceStyle.contract.contentScale, 1.2)
        for style in [HUDEntranceStyle.fade, .slideFromLeft, .slideFromRight, .slideFromTop, .slideFromBottom] {
            XCTAssertNil(style.contentScale)
        }
    }
}
