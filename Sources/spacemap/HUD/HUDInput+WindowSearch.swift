import AppKit
import CoreGraphics

/// Window finder entry. A typed query dims every space without a matching
/// window, and Enter focuses the selected window.
extension HUDInput {
    /// Fills the selection from windows whose title or app contains the query.
    /// Returns false and clears the selection when nothing matches.
    @discardableResult
    func updateWindowMatches(_ query: String) -> Bool {
        guard let state = currentState else { return false }
        let showExtra = config?.showExtraWindows ?? false
        // yabai reports titles now; the window server is only a fallback for
        // windows whose title yabai leaves empty.
        let fallbackTitles = WindowTitleIndex.titles()
        let scored = state.windows.compactMap { window -> (window: YabaiWindow, score: Int)? in
            let title = window.title ?? fallbackTitles[window.id]
            guard window.shouldDisplay(showExtraWindows: showExtra),
                  let score = HUDWindowSearch.score(query: query, app: window.app, title: title)
            else { return nil }
            return (window, score)
        }
        let matches = Array(scored
            .sorted { left, right in
                if left.score != right.score { return left.score > right.score }
                if left.window.app != right.window.app { return left.window.app < right.window.app }
                return left.window.id < right.window.id
            }
            .map(\.window)).prefix(8)
        guard !matches.isEmpty else {
            clearWindowMatches()
            return false
        }
        pendingWindowMatches = matches.map(\.id)
        pendingWindowCursor = 0
        pendingWindowSpaces = Set(matches.map(\.space))
        pendingWindowLabels = Dictionary(uniqueKeysWithValues: matches.map { window in
            let title = (window.title ?? fallbackTitles[window.id]).map { " — " + $0 } ?? ""
            return (window.id, window.app + title)
        })
        publishWindowSelection()
        return true
    }

    func stepWindowMatch(_ delta: Int) {
        guard pendingWindowMatches.count > 1 else { return }
        let count = pendingWindowMatches.count
        pendingWindowCursor = ((pendingWindowCursor + delta) % count + count) % count
        publishWindowSelection()
    }

    func confirmWindowMatch() {
        guard pendingWindowMatches.indices.contains(pendingWindowCursor) else { return }
        let id = pendingWindowMatches[pendingWindowCursor]
        NSLog("spacemap/HUD: focus window \(id)")
        yabaiService?.focusWindow(id)
        onAutoHideActivity?()
        clearLetterEntry()
    }

    func clearWindowMatches() {
        pendingWindowMatches = []
        pendingWindowCursor = 0
        pendingWindowLabels = [:]
        pendingWindowSpaces = []
    }

    private func publishWindowSelection() {
        guard pendingWindowMatches.indices.contains(pendingWindowCursor) else { return }
        let id = pendingWindowMatches[pendingWindowCursor]
        let position = "\(pendingWindowCursor + 1)/\(pendingWindowMatches.count)"
        let label = pendingWindowLabels[id] ?? ""
        let lines = pendingWindowMatches.prefix(8).enumerated().map { offset, matchID in
            (offset == pendingWindowCursor ? "› " : "  ") + (pendingWindowLabels[matchID] ?? "")
        }
        onTypedText?(HUDTypedFeedback(text: "\(position) \(label)", matches: true, lines: lines))
        onMatchingSpacesChanged?(pendingWindowSpaces)
    }
}
