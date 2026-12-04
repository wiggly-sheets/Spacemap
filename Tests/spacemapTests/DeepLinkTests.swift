import XCTest
@testable import spacemap

final class DeepLinkTests: XCTestCase {
    func testParsesAllCanonicalDeepLinks() throws {
        let expected: [(String, DeepLinkAction)] = [
            ("spacemap://toggle-hud", .toggleHUD),
            ("spacemap://pin-hud", .pinHUD),
            ("spacemap://settings", .settings),
            ("spacemap://menu", .menu),
            ("spacemap://config", .config),
            ("spacemap://themes", .themes),
            ("spacemap://update", .update),
            ("spacemap://update-font", .updateFont),
            ("spacemap://space/next", .space(SpaceFocusTarget(argument: "next")!)),
            ("spacemap://space/4", .space(SpaceFocusTarget(argument: "4")!)),
            ("spacemap://config-preset/My%20Work", .configPreset("My Work")),
            ("spacemap://space-template/Deep%20Work", .spaceTemplate("Deep Work")),
            ("spacemap://pin-app/4/Safari", .pinApp(app: "Safari", space: 4)),
        ]

        for (urlString, action) in expected {
            XCTAssertEqual(DeepLinkAction(url: try XCTUnwrap(URL(string: urlString))), action)
        }
    }

    func testParsingIsCaseInsensitive() throws {
        XCTAssertEqual(
            DeepLinkAction(url: try XCTUnwrap(URL(string: "SPACEMAP://SETTINGS"))),
            .settings
        )
    }

    func testSupportsSchemePathForm() throws {
        XCTAssertEqual(
            DeepLinkAction(url: try XCTUnwrap(URL(string: "spacemap:toggle-hud"))),
            .toggleHUD
        )
    }

    func testRejectsUnsupportedURLs() throws {
        let urls = [
            "https://settings",
            "spacemap://unknown",
            "spacemap://settings/extra",
            "spacemap://",
            "spacemap://space",
            "spacemap://space/next/extra",
            "spacemap://space/33",
            "spacemap://config-preset/../escape",
            "spacemap://space-template",
            "spacemap://space-template/work/extra",
            "spacemap://space-template/\(String(repeating: "a", count: 65))",
            "spacemap://pin-app/4",
            "spacemap://pin-app/33/Safari",
            "spacemap://pin-app/0/Safari",
            "spacemap://pin-app/4/",
            "spacemap://settings?open=1",
            "spacemap://settings#top",
        ]

        for urlString in urls {
            XCTAssertNil(DeepLinkAction(url: try XCTUnwrap(URL(string: urlString))))
        }
    }

    func testPendingActionsFlushOnceReady() throws {
        let services = SpacemapServices(
            yabaiService: MockYabaiService(),
            themeStore: makeTemporaryThemeStore(),
            alertsService: Alerts()
        )
        var menuCount = 0
        let service = DeepLinkService(
            hud: services.hud,
            themeStore: services.themeStore,
            showSettings: {},
            showMenu: { menuCount += 1 }
        )
        let menu = try XCTUnwrap(URL(string: "spacemap://menu"))

        service.open(urls: [menu])
        XCTAssertEqual(menuCount, 0)

        service.setReady(true)
        XCTAssertEqual(menuCount, 1)
    }

    func testPendingQueueOverflowDropsOldestAction() throws {
        let services = SpacemapServices(
            yabaiService: MockYabaiService(),
            themeStore: makeTemporaryThemeStore(),
            alertsService: Alerts()
        )
        var menuCount = 0
        let service = DeepLinkService(
            hud: services.hud,
            themeStore: services.themeStore,
            showSettings: {},
            showMenu: { menuCount += 1 }
        )
        let menu = try XCTUnwrap(URL(string: "spacemap://menu"))

        // Cap is 16: the oldest of 19 is dropped, leaving 16.
        service.open(urls: Array(repeating: menu, count: 19))
        XCTAssertEqual(menuCount, 0)

        service.setReady(true)
        XCTAssertEqual(menuCount, 16)
    }
}
