import AppKit
import CoreGraphics

/// Window titles by yabai window id. yabai does not report titles, so read them
/// from the window server when a search keystroke arrives.
enum WindowTitleIndex {
    static func titles() -> [Int: String] {
        guard let list = CGWindowListCopyWindowInfo([.optionAll], kCGNullWindowID) as? [[String: Any]] else {
            return [:]
        }
        var titles: [Int: String] = [:]
        for entry in list {
            guard let number = entry[kCGWindowNumber as String] as? Int,
                  let title = entry[kCGWindowName as String] as? String,
                  !title.isEmpty else { continue }
            titles[number] = title
        }
        return titles
    }
}

/// Text matching for the HUD window finder. A query matches a window when it
/// appears in the window title or the app name.
enum HUDWindowSearch {
    static func matches(query: String, app: String, title: String?) -> Bool {
        let needle = query.lowercased()
        guard !needle.isEmpty else { return false }
        if app.lowercased().contains(needle) { return true }
        return title?.lowercased().contains(needle) ?? false
    }
}
