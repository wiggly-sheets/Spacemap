import XCTest
@testable import spacemap

final class IntentRulesTests: XCTestCase {
    func testSpaceSelectorAcceptsNumbersSelectorsAndNames() {
        XCTAssertEqual(IntentRules.spaceSelector(" 4 "), "4")
        XCTAssertEqual(IntentRules.spaceSelector("Next"), "next")
        XCTAssertEqual(IntentRules.spaceSelector("Code"), "code")
        XCTAssertNil(IntentRules.spaceSelector(""))
        XCTAssertNil(IntentRules.spaceSelector("   "))
        XCTAssertNil(IntentRules.spaceSelector(String(repeating: "a", count: 65)))
    }

    func testSpaceIndexIsOneThroughThirtyTwo() {
        XCTAssertEqual(IntentRules.spaceIndex("1"), 1)
        XCTAssertEqual(IntentRules.spaceIndex("16"), 16)
        XCTAssertEqual(IntentRules.spaceIndex("32"), 32)
        XCTAssertNil(IntentRules.spaceIndex("0"))
        XCTAssertNil(IntentRules.spaceIndex("33"))
        XCTAssertNil(IntentRules.spaceIndex("four"))
    }

    func testLayoutOnlyAcceptsKnownLayouts() {
        XCTAssertEqual(IntentRules.layout("BSP"), "bsp")
        XCTAssertEqual(IntentRules.layout(" stack "), "stack")
        XCTAssertNil(IntentRules.layout("cycle"))
        XCTAssertNil(IntentRules.layout("grid"))
    }

    func testAppAndTemplateNamesAreTrimmedAndBounded() {
        XCTAssertEqual(IntentRules.appName(" Safari "), "Safari")
        XCTAssertNil(IntentRules.appName(""))
        XCTAssertNil(IntentRules.appName(String(repeating: "x", count: 65)))
        XCTAssertEqual(IntentRules.templateName(" Work "), "Work")
        XCTAssertNil(IntentRules.templateName(" "))
    }
}
