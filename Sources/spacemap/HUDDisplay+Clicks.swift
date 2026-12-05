import AppKit

extension HUDDisplay {
    func startCellClickMonitor() {
        guard cellClickMonitor == nil else { return }
        cellClickMonitor = NSEvent.addLocalMonitorForEvents(matching: [.rightMouseDown, .otherMouseDown]) { [weak self] event in
            self?.handleCellClickEvent(event) ?? event
        }
    }

    /// One action per cell, shared with the glyph strip vocabulary.
    func handleCellClick(_ index: Int, action: GlyphStripAction) {
        switch action {
        case .none, .previewSpace:
            return
        case .focusSpace:
            if let state = renderedState,
               !state.spaces.contains(where: { $0.index == index }),
               currentConfig.hudCreatesMissingSpaces,
               SpaceLimits.maximum.contains(index) {
                let last = state.spaces.map(\.index).max() ?? 0
                if index > last {
                    yabaiService.createSpaces(index - last)
                }
            }
            yabaiService.focusSpaceAsync(index)
            delegate?.hide()
        case .destroySpace:
            yabaiService.destroySpace(index)
        case .moveWindowHere:
            yabaiService.moveFocusedWindow(toSpace: index)
        case .mergeWindows:
            guard let state = renderedState,
                  let focused = state.spaces.first(where: { $0.hasFocus == true })?.index else { return }
            let ids = state.windows(forSpace: index).map(\.id)
            guard !ids.isEmpty else { return }
            yabaiService.moveWindows(ids, toSpace: focused)
        case .toggleFullscreen:
            yabaiService.toggleWindowFullscreen()
        case .floatWindow:
            yabaiService.toggleWindowFloat()
        case .balanceWindows:
            yabaiService.balanceWindows()
        }
    }

    /// Right and middle clicks never reach SwiftUI's tap gesture.
    func handleCellClickEvent(_ event: NSEvent) -> NSEvent? {
        guard let panel = event.window as? NSPanel,
              panel === self.panel || displayPanels.values.contains(where: { $0 === panel }) else {
            return event
        }
        let action: GlyphStripAction
        if event.type == .rightMouseDown {
            action = currentConfig.hudRightClickAction
        } else {
            guard event.buttonNumber == 2 else { return event }
            action = currentConfig.hudMiddleClickAction
        }
        guard action != .none, let state = renderedState else { return event }
        let screenPoint = panel.convertPoint(toScreen: event.locationInWindow)
        let cgPoint = CGPoint(x: screenPoint.x, y: quartzMainScreenFrame.maxY - screenPoint.y)
        guard let index = computeCellFrames(state: state).first(where: { $0.frame.contains(cgPoint) })?.spaceIndex else {
            return event
        }
        handleCellClick(index, action: action)
        return nil
    }
}
