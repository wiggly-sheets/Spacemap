import XCTest
@testable import spacemap

final class SettingsSearchTests: XCTestCase {
    func testEmptyQueryMatchesEverything() {
        XCTAssertTrue(SettingsSearch.matches(query: "", text: "grid layout"))
    }

    func testMatchIgnoresCaseAndTokenOrder() {
        XCTAssertTrue(SettingsSearch.matches(query: "LAYOUT grid", text: "grid layout columns"))
        XCTAssertFalse(SettingsSearch.matches(query: "grid thumbnail", text: "grid layout columns"))
    }

    func testKeywordTextMatches() {
        XCTAssertTrue(SettingsSearch.matches(query: "opacity", text: "appearance hud glass opacity tint strength"))
        XCTAssertTrue(SettingsSearch.matches(query: "screen recording", text: "advanced permissions accessibility permission screen recording trust"))
        XCTAssertFalse(SettingsSearch.matches(query: "keyboard", text: "appearance hud glass opacity"))
    }
}
