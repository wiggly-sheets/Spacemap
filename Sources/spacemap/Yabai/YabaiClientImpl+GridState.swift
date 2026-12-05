import Foundation
import AppKit

extension YabaiClientImpl {
    func buildGridState(config: SpacemapConfig, focusedIndex: Int? = nil) -> GridState {
        // NSScreen.main is main-only: capture on main, pass in.
        let displayBounds = Self.mainDisplayBounds()
        guard isYabaiRunning() else {
            return GridState(config: config, spaces: [], windows: [], displayBounds: displayBounds, focusedIndex: nil)
        }
        // Spaces and windows are separate yabai processes, so run them at the
        // same time. A failed query falls back to the cached snapshot, which
        // is only empty once that snapshot is older than the stale window.
        let box = SnapshotBox()
        let group = DispatchGroup()
        group.enter()
        DispatchQueue.global(qos: .userInitiated).async {
            defer { group.leave() }
            let spaces = (try? self.cachedSpaces()) ?? []
            box.setSpaces(spaces)
        }
        group.enter()
        DispatchQueue.global(qos: .userInitiated).async {
            defer { group.leave() }
            let windows = (try? self.cachedWindows()) ?? []
            box.setWindows(windows)
        }
        group.wait()
        PerfLog.mark("grid-snapshot")
        let displays = cachedDisplays()
        var spaces = box.spaces
        var windows = box.windows
        if spaces.isEmpty && windows.isEmpty {
            // Both queries failed and their caches aged out; keep the last
            // good grid instead of publishing a blank one.
            spaces = staleSpaceSnapshot() ?? []
            windows = staleWindowSnapshot() ?? []
        }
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

}

/// Holds the two snapshot results written from separate threads.
private final class SnapshotBox {
    private let lock = NSLock()
    private var storedSpaces: [YabaiSpace] = []
    private var storedWindows: [YabaiWindow] = []

    var spaces: [YabaiSpace] { lock.lock(); defer { lock.unlock() }; return storedSpaces }
    var windows: [YabaiWindow] { lock.lock(); defer { lock.unlock() }; return storedWindows }

    func setSpaces(_ spaces: [YabaiSpace]) { lock.lock(); storedSpaces = spaces; lock.unlock() }
    func setWindows(_ windows: [YabaiWindow]) { lock.lock(); storedWindows = windows; lock.unlock() }
}
