import XCTest
@testable import spacemap

final class SpacePinRulesTests: XCTestCase {
    func testAppNameIsEscapedAsAnAnchoredRegex() {
        XCTAssertEqual(SpacePinRules.regexEscaped("Safari"), "Safari")
        XCTAssertEqual(SpacePinRules.regexEscaped("App.exe (beta)"), "App\\.exe \\(beta\\)")
        XCTAssertEqual(SpacePinRules.regexEscaped("a+b*c?d|e$"), "a\\+b\\*c\\?d\\|e\\$")
    }

    func testRulesSkipInvalidPinsAndSortByName() {
        let rules = SpacePinRules.rules(for: ["Safari": 2, "  ": 3, "Mail": 1, "Terminal": 17, "Notes": 0, "Bad": 40])
        XCTAssertEqual(rules.map(\.app), ["Mail", "Safari", "Terminal"])
        XCTAssertEqual(rules.map(\.space), [1, 2, 17])
    }

    func testRuleArgumentsCarryLabelAndSpace() {
        let rule = SpacePinRules.rules(for: ["Visual Studio Code": 4])[0]
        XCTAssertEqual(rule.label, "spacemap-pin-visual-studio-code-4")
        XCTAssertEqual(rule.arguments, [
            "-m", "rule", "--add",
            "label=spacemap-pin-visual-studio-code-4",
            "app=^Visual Studio Code$",
            "space=4"
        ])
    }
}
