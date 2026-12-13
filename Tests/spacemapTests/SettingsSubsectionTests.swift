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

    func testSubsectionIDsAreUniqueAcrossPanes() {
        let ids = SettingsView.SidebarSection.allCases.flatMap { $0.subsections.map(\.id) }
        XCTAssertEqual(Set(ids).count, ids.count,
                       "SidebarID resolution assumes one owner per subsection id")
    }

    func testSidebarSelectionFollowsTheScrolledSubsection() {
        XCTAssertEqual(
            SidebarID.selection(selectedSection: .hud, currentSubsection: "behavior.hud", isSelectedSectionExpanded: true),
            .subsection("behavior.hud")
        )
        XCTAssertEqual(
            SidebarID.selection(selectedSection: .hud, currentSubsection: nil, isSelectedSectionExpanded: true),
            .section(.hud)
        )
        XCTAssertEqual(
            SidebarID.selection(selectedSection: .hud, currentSubsection: "grid", isSelectedSectionExpanded: true),
            .section(.hud),
            "a subsection from another pane must not highlight inside this one"
        )
        XCTAssertEqual(
            SidebarID.selection(selectedSection: .hud, currentSubsection: "behavior.hud", isSelectedSectionExpanded: false),
            .section(.hud),
            "a collapsed section renders no subsection rows, so its header keeps the highlight"
        )
    }

    func testSidebarSelectionResolvesToSectionAndSubsection() {
        let header = SidebarID.resolve(.section(.spaces))
        XCTAssertEqual(header?.section, .spaces)
        XCTAssertEqual(header?.subsection.id, "grid")

        let row = SidebarID.resolve(.subsection("behavior.spacePins"))
        XCTAssertEqual(row?.section, .spaces)
        XCTAssertEqual(row?.subsection.title, "Space Pins")

        XCTAssertNil(SidebarID.resolve(.subsection("no.such.id")))
    }

    func testSpacesPaneOwnsPinsAndTemplates() {
        let spaces = SettingsView.SidebarSection.spaces.subsections.map(\.id)
        XCTAssertTrue(spaces.contains("behavior.spacePins"))
        XCTAssertTrue(spaces.contains("behavior.spaceTemplates"))
        XCTAssertFalse(SettingsView.SidebarSection.hud.subsections.map(\.id).contains("behavior.spacePins"))
    }
}
