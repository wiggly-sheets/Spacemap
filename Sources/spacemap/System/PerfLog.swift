import Foundation
import os

/// Opt-in timing marks. Run the app with SPACEMAP_PERF=1; marks go to
/// `spacemap-perf.log` in the temp folder, to NSLog, and to Instruments
/// signposts. scripts/perf.sh reads the file.
enum PerfLog {
    static let isEnabled = ProcessInfo.processInfo.environment["SPACEMAP_PERF"] == "1"

    private static let log = OSLog(subsystem: "com.zm.spacemap", category: "perf")
    private static let fileURL = URL(fileURLWithPath: NSTemporaryDirectory())
        .appendingPathComponent("spacemap-perf.log")
    private static let start = Date()
    private static var last = start
    private static var didTruncate = false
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
        let line = String(format: "%@ +%.1fms (%.1fms)\n", label, total, step)
        NSLog("spacemap/perf: %@", line.trimmingCharacters(in: .newlines))
        write(line)
    }

    private static func write(_ line: String) {
        let data = Data(line.utf8)
        if !didTruncate {
            didTruncate = true
            try? data.write(to: fileURL)
            return
        }
        guard let handle = try? FileHandle(forWritingTo: fileURL) else { return }
        defer { try? handle.close() }
        _ = try? handle.seekToEnd()
        try? handle.write(contentsOf: data)
    }
}
