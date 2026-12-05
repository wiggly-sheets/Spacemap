import XCTest
@testable import spacemap

/// The encoder and decoder must agree on every key they write: a config that
/// Spacemap saved must reload without repair and re-encode to the same bytes.
final class ConfigGoldenRoundTripTests: XCTestCase {
    func testWrittenConfigReloadsAndReencodesIdentically() throws {
        var config = SpacemapConfig.default
        config.cols = 5
        config.cellStyle = .hybrid
        config.jumpToSpaceEnabled = true
        config.hudEntranceStyle = .grow
        config.spacePins = ["Safari": 3]
        config.spaceNames = [1: "Code", 4: "Chat"]
        config.hudKeys[.close] = [Hotkey.parseHotkey("escape")!]

        let first = ConfigLoader.tomlConfigString(from: config, includeHeaderComments: true)
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("spacemap-golden-\(UUID().uuidString).toml")
        try first.write(to: url, atomically: true, encoding: .utf8)
        defer { try? FileManager.default.removeItem(at: url) }

        let loaded = ConfigLoader.load(from: url.path, silentMode: true)
        XCTAssertFalse(loaded.needsRepair)
        let second = ConfigLoader.tomlConfigString(from: loaded.config, includeHeaderComments: true)
        XCTAssertEqual(first, second)
    }
}
