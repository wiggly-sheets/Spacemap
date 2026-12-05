import XCTest
@testable import spacemap

/// Locks the written TOML to a checked-in file, so a key rename or a reordered
/// line fails here instead of silently changing users' configs.
final class ConfigGoldenRoundTripTests: XCTestCase {
    private var fixtureURL: URL {
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .appendingPathComponent("Fixtures/config-golden.toml")
    }

    func testDefaultConfigWritesTheGoldenFile() throws {
        let golden = try String(contentsOf: fixtureURL, encoding: .utf8)
        XCTAssertEqual(
            ConfigLoader.tomlConfigString(from: .default, includeHeaderComments: true),
            golden
        )
    }

    func testGoldenFileLoadsWithoutRepairAndReencodesToItself() throws {
        let golden = try String(contentsOf: fixtureURL, encoding: .utf8)
        let loaded = ConfigLoader.load(from: fixtureURL.path, silentMode: true)
        XCTAssertFalse(loaded.needsRepair)
        XCTAssertEqual(
            ConfigLoader.tomlConfigString(from: loaded.config, includeHeaderComments: true),
            golden
        )
    }

    func testEditedConfigReloadsUnrepaired() throws {
        var config = SpacemapConfig.default
        config.cols = 5
        config.cellStyle = .hybrid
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
        XCTAssertEqual(
            ConfigLoader.tomlConfigString(from: loaded.config, includeHeaderComments: true),
            first
        )
    }
}
