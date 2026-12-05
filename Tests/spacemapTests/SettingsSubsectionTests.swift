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

    func testHUDPaneListsEveryHUDSection() {
        let ids = SettingsView.SidebarSection.hud.subsections.map(\.id)
        for id in [
            "behavior.hudClicks",
            "behavior.spacePins",
            "behavior.spaceTemplates",
            "behavior.gestures"
        ] {
            XCTAssertTrue(ids.contains(id), id)
        }
    }
}
