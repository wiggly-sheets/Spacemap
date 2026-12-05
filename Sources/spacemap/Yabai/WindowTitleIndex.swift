import AppKit
import CoreGraphics

/// Window titles by yabai window id, read from the window server. yabai reports
/// a title itself, so this is only a fallback for empty ones.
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

/// Text matching for the HUD window finder. Every query word must hit the app
/// name or window title, by substring or by subsequence; the score decides order.
enum HUDWindowSearch {
    static func matches(query: String, app: String, title: String?) -> Bool {
        score(query: query, app: app, title: title) != nil
    }

    /// Higher is a better match. Prefix beats substring, substring beats
    /// subsequence, and an app-name hit beats a title hit at the same tier.
    static func score(query: String, app: String, title: String?) -> Int? {
        let words = query.lowercased().split(whereSeparator: \.isWhitespace).map(String.init)
        guard !words.isEmpty else { return nil }
        let appName = app.lowercased()
        let windowTitle = title?.lowercased() ?? ""
        var total = 0
        for word in words {
            guard let score = wordScore(word, app: appName, title: windowTitle) else { return nil }
            total += score
        }
        return total
    }

    private static func wordScore(_ word: String, app: String, title: String) -> Int? {
        if app == word { return 1000 }
        if app.hasPrefix(word) { return 900 }
        if title == word { return 850 }
        if title.hasPrefix(word) { return 800 }
        if app.split(separator: " ").contains(where: { $0.hasPrefix(word) }) { return 750 }
        if app.contains(word) { return 700 }
        if title.contains(word) { return 600 }
        if let gaps = subsequenceGaps(word, in: app) { return 400 - gaps }
        if let gaps = subsequenceGaps(word, in: title) { return 300 - gaps }
        return nil
    }

    /// Nil on no subsequence match; otherwise the number of skipped characters,
    /// so a tight match ("sfa" in "Safari") ranks above a scattered one.
    static func subsequenceGaps(_ word: String, in text: String) -> Int? {
        var searchStart = text.startIndex
        var gaps = 0
        for character in word {
            guard let found = text[searchStart...].firstIndex(of: character) else { return nil }
            gaps += text.distance(from: searchStart, to: found)
            searchStart = text.index(after: found)
        }
        return gaps
    }
}
