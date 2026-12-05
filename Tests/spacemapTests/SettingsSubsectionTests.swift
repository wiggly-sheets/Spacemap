import XCTest
@testable import spacemap

final class SettingsSubsectionTests: XCTestCase {
    func testEverySubsectionHasItsOwnGroup() {
        for section in SettingsView.SidebarSection.allCases {
            for subsection in section.subsections {
                XCTAssertFalse(subsection.group.isEmpty, subsection.id)
                XCTAssertNotEqual(subsection.group, "More", subsection.id)
            }
        }
    }

    func testHUDPaneListsItsSectionsInOrder() {
        let ids = SettingsView.SidebarSection.hud.subsections.map(\.id)
        XCTAssertEqual(ids, [
            "appearance.hud", "appearance.spaces", "appearance.themeEditor",
            "behavior.hud", "behavior.navigation", "behavior.windowDrop",
            "behavior.hudClicks", "behavior.gestures",
            "behavior.animations", "behavior.search", "behavior.feedback",
        ])
    }

    func testPermissionsLiveInGeneral() {
        XCTAssertTrue(SettingsView.SidebarSection.general.subsections.map(\.id).contains("general.permissions"))
        XCTAssertFalse(SettingsView.SidebarSection.advanced.subsections.map(\.id).contains("advanced.permissions"))
    }

    func testSpacesPaneOwnsPinsAndTemplates() {
        let spaces = SettingsView.SidebarSection.spaces.subsections.map(\.id)
        XCTAssertTrue(spaces.contains("behavior.spacePins"))
        XCTAssertTrue(spaces.contains("behavior.spaceTemplates"))
        XCTAssertFalse(SettingsView.SidebarSection.hud.subsections.map(\.id).contains("behavior.spacePins"))
    }
}
