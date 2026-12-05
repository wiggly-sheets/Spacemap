import Foundation
import os

/// Opt-in timing marks. Run the app with SPACEMAP_PERF=1 and look for
/// "spacemap/perf:" lines; scripts/perf.sh does this and prints a summary.
/// The same marks are emitted as signposts, so Instruments shows them on a
/// timeline even without the log.
enum PerfLog {
    static let isEnabled = ProcessInfo.processInfo.environment["SPACEMAP_PERF"] == "1"

    private static let log = OSLog(subsystem: "com.zm.spacemap", category: "perf")
    private static let start = Date()
    private static var last = start
    private static let lock = NSLock()

    static func mark(_ label: String) {
        guard isEnabled else { return }
        os_signpost(.event, log: log, name: "mark", "%{public}@", label)
        lock.lock()
        defer { lock.unlock() }
        let now = Date()
        let total = now.timeIntervalSince(start) * 1000
        let step = now.timeIntervalSince(last) * 1000
        last = now
        NSLog("spacemap/perf: %@ +%.1fms (%.1fms)", label, total, step)
    }
}
