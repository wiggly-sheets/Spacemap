import XCTest
@testable import spacemap

final class YabaiClientSnapshotTests: YabaiClientImplTestCase {
    func testQuerySpacesKeepsLastGoodSnapshotWhenTransientQueryFails() throws {
        var now: TimeInterval = 1_000
        client.uptimeOverride = { now }
        client.yabaiExecutableOverride = true
        client.yabaiProcessCheck = { true }
        client.commandRunnerOverride = { _, arguments, _ in
            if arguments.contains("--spaces") { return self.spacesJSON([1, 2], focused: 1) }
            return ""
        }

        XCTAssertEqual(try client.querySpaces().map(\.index), [1, 2])

        now += 1
        client.commandRunnerOverride = { _, arguments, _ in
            if arguments.contains("--spaces") {
                throw NSError(domain: "test", code: 1, userInfo: [NSLocalizedDescriptionKey: "timeout"])
            }
            return ""
        }

        XCTAssertEqual(try client.querySpaces().map(\.index), [1, 2],
                       "a failed refresh must not discard the last good spaces snapshot")
    }

    func testBuildGridStateRejectsAHalfFreshSnapshot() {
        var now: TimeInterval = 3_000
        client.uptimeOverride = { now }
        client.yabaiExecutableOverride = true
        client.yabaiProcessCheck = { true }
        client.commandRunnerOverride = { _, arguments, _ in
            if arguments.contains("--spaces") { return self.spacesJSON([1, 2], focused: 1) }
            if arguments.contains("--windows") { return self.windowsJSON([10, 20]) }
            if arguments.contains("--displays") { return self.displaysJSON }
            return ""
        }

        let first = client.buildGridState(config: .default)
        XCTAssertEqual(first.spaces.map(\.index), [1, 2])
        XCTAssertEqual(first.windows.map(\.id), [10, 20])

        now += 1
        client.commandRunnerOverride = { _, arguments, _ in
            if arguments.contains("--spaces") {
                throw NSError(domain: "test", code: 1, userInfo: [NSLocalizedDescriptionKey: "timeout"])
            }
            if arguments.contains("--windows") { return self.windowsJSON([30]) }
            if arguments.contains("--displays") { return self.displaysJSON }
            return ""
        }

        let second = client.buildGridState(config: .default)
        XCTAssertEqual(second.spaces.map(\.index), [1, 2],
                       "a failed spaces query must not publish an empty grid")
        XCTAssertEqual(second.windows.map(\.id), [10, 20],
                       "fresh windows must not pair with stale spaces")
    }

    func testBuildGridStateDoesNotBlankOnTransientQueryFailure() {
        var now: TimeInterval = 2_000
        client.uptimeOverride = { now }
        client.yabaiExecutableOverride = true
        client.yabaiProcessCheck = { true }
        client.commandRunnerOverride = { _, arguments, _ in
            if arguments.contains("--spaces") { return self.spacesJSON([1, 2], focused: 1) }
            if arguments.contains("--windows") { return self.windowsJSON([10, 20]) }
            if arguments.contains("--displays") { return self.displaysJSON }
            return ""
        }

        let first = client.buildGridState(config: .default)
        XCTAssertEqual(first.spaces.count, 2)
        XCTAssertEqual(first.windows.count, 2)

        now += 1
        client.commandRunnerOverride = { _, arguments, _ in
            if arguments.contains("--spaces") || arguments.contains("--windows") {
                throw NSError(domain: "test", code: 1, userInfo: [NSLocalizedDescriptionKey: "timeout"])
            }
            if arguments.contains("--displays") { return self.displaysJSON }
            return ""
        }

        let second = client.buildGridState(config: .default)
        XCTAssertEqual(second.spaces.map(\.index), [1, 2],
                       "transient spaces failure must keep the last good grid")
        XCTAssertEqual(second.windows.map(\.id), [10, 20],
                       "transient windows failure must keep the last good grid")
        XCTAssertEqual(second.focusedIndex, 1)
    }

    /// A spawn-time error (EACCES, quarantine, binary gone) is not a
    /// `ProcessRunner.Failure`, so it must still surface as a yabai command
    /// failure instead of raw Cocoa/POSIX text.
    func testSpawnErrorSurfacesAsYabaiCommandFailure() {
        client.yabaiExecutableOverride = true
        client.yabaiProcessCheck = { true }
        client.commandRunnerOverride = { _, _, _ in
            throw NSError(domain: "test", code: 1, userInfo: [NSLocalizedDescriptionKey: "Permission denied"])
        }

        XCTAssertThrowsError(try client.querySpaces()) { error in
            let message = error.localizedDescription
            XCTAssertTrue(message.contains("yabai -m query --spaces failed with status -1"),
                          "spawn errors must surface as a yabai command failure: \(message)")
            XCTAssertTrue(message.contains("Permission denied"), message)
        }
    }

    func testMissingBinaryServesLastGoodThenExpiresAfterStaleTTL() throws {
        var now: TimeInterval = 4_000
        client.uptimeOverride = { now }
        client.yabaiExecutableOverride = true
        client.yabaiProcessCheck = { true }
        client.commandRunnerOverride = { _, arguments, _ in
            if arguments.contains("--spaces") { return self.spacesJSON([1]) }
            return ""
        }

        XCTAssertEqual(try client.querySpaces().map(\.index), [1])

        now += 1
        client.yabaiExecutableOverride = false
        XCTAssertEqual(try client.querySpaces().map(\.index), [1],
                       "missing yabai must serve last-good, not a cached empty result")

        now += 6
        XCTAssertThrowsError(try client.querySpaces(),
                             "last-good snapshots must expire after the stale TTL")
    }

    func testEmptySpacesResultDoesNotEvictGoodSnapshot() throws {
        var now: TimeInterval = 5_000
        client.uptimeOverride = { now }
        client.yabaiExecutableOverride = true
        client.yabaiProcessCheck = { true }
        client.commandRunnerOverride = { _, arguments, _ in
            if arguments.contains("--spaces") { return self.spacesJSON([1]) }
            return ""
        }

        XCTAssertEqual(try client.querySpaces().map(\.index), [1])

        now += 1
        client.commandRunnerOverride = { _, arguments, _ in
            if arguments.contains("--spaces") { return "[]" }
            return ""
        }

        XCTAssertEqual(try client.querySpaces().map(\.index), [1],
                       "a transient empty spaces result must not replace a good snapshot")
    }

    /// Two invalidations during one query make `cachedSpaces` skip the cache
    /// write; that pair is still fresh and must not fall back to a grid from
    /// before the invalidations.
    func testBuildGridStateKeepsFreshUncachedPairAfterGenerationChurn() {
        var now: TimeInterval = 6_000
        client.uptimeOverride = { now }
        client.yabaiExecutableOverride = true
        client.yabaiProcessCheck = { true }
        var churn = false
        client.commandRunnerOverride = { _, arguments, _ in
            if churn {
                self.client.invalidateSnapshotCaches()
                self.client.invalidateSnapshotCaches()
            }
            if arguments.contains("--spaces") {
                return churn ? self.spacesJSON([9], focused: 9) : self.spacesJSON([1], focused: 1)
            }
            if arguments.contains("--windows") { return self.windowsJSON([churn ? 90 : 10]) }
            if arguments.contains("--displays") { return self.displaysJSON }
            return ""
        }

        XCTAssertEqual(client.buildGridState(config: .default).spaces.map(\.index), [1])

        churn = true
        now += 1
        let second = client.buildGridState(config: .default)
        XCTAssertEqual(second.spaces.map(\.index), [9],
                       "a fresh uncached query must replace the older last good grid")
        XCTAssertEqual(second.windows.map(\.id), [90])
    }

    /// A user-initiated refresh must never re-read pre-mutation state: once
    /// invalidated, a failing query surfaces the failure, not the old grid.
    func testInvalidateSnapshotCachesDropsLastGoodGrid() {
        var now: TimeInterval = 7_000
        client.uptimeOverride = { now }
        client.yabaiExecutableOverride = true
        client.yabaiProcessCheck = { true }
        var failing = false
        client.commandRunnerOverride = { _, arguments, _ in
            if failing {
                throw NSError(domain: "test", code: 1, userInfo: [NSLocalizedDescriptionKey: "timeout"])
            }
            if arguments.contains("--spaces") { return self.spacesJSON([1, 2], focused: 1) }
            if arguments.contains("--windows") { return self.windowsJSON([10, 20]) }
            if arguments.contains("--displays") { return self.displaysJSON }
            return ""
        }

        XCTAssertEqual(client.buildGridState(config: .default).spaces.count, 2)

        client.invalidateSnapshotCaches()
        failing = true
        now += 1
        let after = client.buildGridState(config: .default)
        XCTAssertEqual(after.spaces.count, 0,
                       "a mutation then a failed query must not return the pre-mutation grid")
        XCTAssertEqual(after.windows.count, 0)
    }

    /// An empty grid is a real state, not a transient failure: once the stale
    /// fallbacks expire the HUD must go empty instead of pinning the old grid.
    func testBuildGridStatePublishesAnEmptyGrid() {
        var now: TimeInterval = 8_000
        client.uptimeOverride = { now }
        client.yabaiExecutableOverride = true
        client.yabaiProcessCheck = { true }
        var empty = false
        client.commandRunnerOverride = { _, arguments, _ in
            if empty {
                if arguments.contains("--displays") { return self.displaysJSON }
                return "[]"
            }
            if arguments.contains("--spaces") { return self.spacesJSON([1, 2], focused: 1) }
            if arguments.contains("--windows") { return self.windowsJSON([10, 20]) }
            if arguments.contains("--displays") { return self.displaysJSON }
            return ""
        }

        XCTAssertEqual(client.buildGridState(config: .default).spaces.count, 2)

        empty = true
        now += 6
        let after = client.buildGridState(config: .default)
        XCTAssertEqual(after.spaces.count, 0,
                       "a fresh empty result must replace the last good grid")
        XCTAssertEqual(after.windows.count, 0)
    }


    // MARK: - Snapshot coalescing

}
