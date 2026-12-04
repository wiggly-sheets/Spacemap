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
        let titles = WindowTitleIndex.titles()
        let matches = state.windows.filter { window in
            window.shouldDisplay(showExtraWindows: showExtra)
                && HUDWindowSearch.matches(query: query, app: window.app, title: titles[window.id])
        }
        guard !matches.isEmpty else {
            clearWindowMatches()
            return false
        }
        pendingWindowMatches = matches.map(\.id)
        pendingWindowCursor = 0
        pendingWindowSpaces = Set(matches.map(\.space))
        pendingWindowLabels = Dictionary(uniqueKeysWithValues: matches.map { window in
            let title = titles[window.id].map { " — " + $0 } ?? ""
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
        onTypedText?(HUDTypedFeedback(text: "\(position) \(label)", matches: true))
        onMatchingSpacesChanged?(pendingWindowSpaces)
    }
}
