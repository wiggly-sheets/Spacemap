import XCTest
@testable import spacemap

/// ThemeMode is pure policy: which theme slot a mode paints, and how an
/// empty slot falls back to the single pinned theme.
final class ThemeModeTests: XCTestCase {
    func testPinnedModesIgnoreTheSystemAppearanceForDarkness() {
        XCTAssertFalse(ThemeMode.light.usesDark(systemDark: true))
        XCTAssertFalse(ThemeMode.light.isDark)
        XCTAssertTrue(ThemeMode.dark.usesDark(systemDark: false))
        XCTAssertTrue(ThemeMode.dark.isDark)
        XCTAssertTrue(ThemeMode.auto.usesDark(systemDark: true))
        XCTAssertFalse(ThemeMode.auto.usesDark(systemDark: false))
    }

    func testThemeModeResolvesLightDarkSlotsAndPinsEmptySlots() {
        // Pinned modes ignore the system appearance and the other slot.
        XCTAssertEqual(ThemeMode.light.resolvedThemeName(pinned: "pinned", light: "lightTheme", dark: "darkTheme", systemDark: true), "lightTheme")
        XCTAssertEqual(ThemeMode.light.resolvedThemeName(pinned: "pinned", light: "lightTheme", dark: "darkTheme", systemDark: false), "lightTheme")
        XCTAssertEqual(ThemeMode.dark.resolvedThemeName(pinned: "pinned", light: "lightTheme", dark: "darkTheme", systemDark: true), "darkTheme")
        XCTAssertEqual(ThemeMode.dark.resolvedThemeName(pinned: "pinned", light: "lightTheme", dark: "darkTheme", systemDark: false), "darkTheme")

        // Auto follows the system appearance.
        XCTAssertEqual(ThemeMode.auto.resolvedThemeName(pinned: "pinned", light: "lightTheme", dark: "darkTheme", systemDark: true), "darkTheme")
        XCTAssertEqual(ThemeMode.auto.resolvedThemeName(pinned: "pinned", light: "lightTheme", dark: "darkTheme", systemDark: false), "lightTheme")

        // Both slots empty: the pinned theme wins in every mode and state.
        for mode in ThemeMode.allCases {
            for systemDark in [true, false] {
                XCTAssertEqual(mode.resolvedThemeName(pinned: "pinned", light: "", dark: "", systemDark: systemDark), "pinned")
            }
        }

        // One slot set: only the empty side falls back to the pinned theme.
        XCTAssertEqual(ThemeMode.dark.resolvedThemeName(pinned: "pinned", light: "lightTheme", dark: "", systemDark: false), "pinned")
        XCTAssertEqual(ThemeMode.auto.resolvedThemeName(pinned: "pinned", light: "lightTheme", dark: "", systemDark: true), "pinned")
        XCTAssertEqual(ThemeMode.auto.resolvedThemeName(pinned: "pinned", light: "lightTheme", dark: "", systemDark: false), "lightTheme")
        XCTAssertEqual(ThemeMode.light.resolvedThemeName(pinned: "pinned", light: "", dark: "darkTheme", systemDark: true), "pinned")
        XCTAssertEqual(ThemeMode.auto.resolvedThemeName(pinned: "pinned", light: "", dark: "darkTheme", systemDark: false), "pinned")
        XCTAssertEqual(ThemeMode.auto.resolvedThemeName(pinned: "pinned", light: "", dark: "darkTheme", systemDark: true), "darkTheme")

        // The config convenience delegates to the same matrix.
        var config = SpacemapConfig.default
        config.theme = "pinned"
        config.themeLight = "lightTheme"
        config.themeDark = "darkTheme"
        config.mode = .auto
        XCTAssertEqual(config.effectiveThemeName(systemDark: true), "darkTheme")
        XCTAssertEqual(config.effectiveThemeName(systemDark: false), "lightTheme")
        config.mode = .light
        XCTAssertEqual(config.effectiveThemeName(systemDark: true), "lightTheme")
        config.mode = .dark
        XCTAssertEqual(config.effectiveThemeName(systemDark: false), "darkTheme")
        config.themeLight = ""
        config.themeDark = ""
        config.mode = .auto
        XCTAssertEqual(config.effectiveThemeName(systemDark: true), "pinned")
        XCTAssertEqual(config.effectiveThemeName(systemDark: false), "pinned")
    }
}
