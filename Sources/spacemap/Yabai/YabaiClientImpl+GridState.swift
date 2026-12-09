import Foundation
import AppKit

extension YabaiClientImpl {
    func buildGridState(config: SpacemapConfig, focusedIndex: Int? = nil) -> GridState {
        // NSScreen.main is main-only: capture on main, pass in.
        let displayBounds = Self.mainDisplayBounds()
        guard isYabaiRunning() else {
            return GridState(config: config, spaces: [], windows: [], displayBounds: displayBounds, focusedIndex: nil)
        }
        // Spaces, windows and displays are separate yabai processes, so run
        // them at the same time. Both must come from the same moment: a grid with fresh
        // windows and no spaces would draw empty cells.
        let box = SnapshotBox()
        let group = DispatchGroup()
        group.enter()
        DispatchQueue.global(qos: .userInitiated).async {
            defer { group.leave() }
            box.setSpaces(Result { try self.cachedSpaces() })
        }
        group.enter()
        DispatchQueue.global(qos: .userInitiated).async {
            defer { group.leave() }
            box.setWindows(Result { try self.cachedWindows() })
        }
        group.enter()
        DispatchQueue.global(qos: .userInitiated).async {
            defer { group.leave() }
            box.setDisplays(self.cachedDisplays())
        }
        group.wait()
        PerfLog.mark("grid-snapshot")
        let displays = box.displays
        let (spaces, windows) = resolvedSnapshot(spaces: box.spaces, windows: box.windows)
        let resolvedFocus = focusedIndex ?? spaces.first { $0.hasFocus }?.index
        return GridState(config: config, spaces: spaces, windows: windows, displayBounds: displayBounds, focusedIndex: resolvedFocus, displays: displays)
    }

    static let boundsLock = NSLock()
    static var cachedMainBounds = CGRect(x: 0, y: 0, width: 2560, height: 1440)

    static func mainDisplayBounds() -> CGRect {
        let fallback = CGRect(x: 0, y: 0, width: 2560, height: 1440)
        if Thread.isMainThread {
            let bounds = NSScreen.main?.frame ?? fallback
            boundsLock.lock()
            cachedMainBounds = bounds
            boundsLock.unlock()
            return bounds
        }
        // Never main.sync: buildGridState runs off-main and main may wait
        // on it. Refresh cache async, return last known bounds now.
        DispatchQueue.main.async {
            let bounds = NSScreen.main?.frame ?? fallback
            boundsLock.lock()
            cachedMainBounds = bounds
            boundsLock.unlock()
        }
        boundsLock.lock()
        defer { boundsLock.unlock() }
        return cachedMainBounds
    }

    /// Publishes the fresh pair only when both queries succeeded; otherwise
    /// repeats the last good pair so the HUD never mixes two snapshots.
    private func resolvedSnapshot(
        spaces: Result<[YabaiSpace], Error>,
        windows: Result<[YabaiWindow], Error>
    ) -> ([YabaiSpace], [YabaiWindow]) {
        // A stale snapshot means a query fell back while the other moved on.
        // No cached age means the value came straight from a query, so it is
        // fresh: a generation bump during the query skips the cache write.
        let spacesFresh = (spacesSnapshotAge() ?? 0) < snapshotCacheTTL
        let windowsFresh = (windowsSnapshotAge() ?? 0) < snapshotCacheTTL
        if case .success(let freshSpaces) = spaces,
           case .success(let freshWindows) = windows,
           spacesFresh, windowsFresh {
            // A fresh empty pair is the real state (yabai reports no spaces);
            // keep the older grid only as a fallback for failing queries.
            if !freshSpaces.isEmpty || !freshWindows.isEmpty {
                cacheLock.lock()
                lastGoodGrid = (freshSpaces, freshWindows)
                cacheLock.unlock()
            }
            return (freshSpaces, freshWindows)
        }
        cacheLock.lock()
        let lastGood = lastGoodGrid
        cacheLock.unlock()
        if let lastGood { return (lastGood.spaces, lastGood.windows) }
        return ((try? spaces.get()) ?? [], (try? windows.get()) ?? [])
    }
}

/// Holds the two snapshot results written from separate threads.
private final class SnapshotBox {
    private let lock = NSLock()
    private var storedSpaces: Result<[YabaiSpace], Error> = .success([])
    private var storedWindows: Result<[YabaiWindow], Error> = .success([])
    private var storedDisplays: [YabaiDisplay] = []

    var displays: [YabaiDisplay] { lock.lock(); defer { lock.unlock() }; return storedDisplays }
    var spaces: Result<[YabaiSpace], Error> { lock.lock(); defer { lock.unlock() }; return storedSpaces }
    var windows: Result<[YabaiWindow], Error> { lock.lock(); defer { lock.unlock() }; return storedWindows }

    func setSpaces(_ spaces: Result<[YabaiSpace], Error>) { lock.lock(); storedSpaces = spaces; lock.unlock() }
    func setWindows(_ windows: Result<[YabaiWindow], Error>) { lock.lock(); storedWindows = windows; lock.unlock() }
    func setDisplays(_ displays: [YabaiDisplay]) { lock.lock(); storedDisplays = displays; lock.unlock() }
}
