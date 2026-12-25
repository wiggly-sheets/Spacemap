import AppKit
import SwiftUI

extension HUDDisplay {
    /// Installs the SwiftUI grid in the panel's glass container. The container
    /// keeps a native glass sibling below the content so the effect samples the
    /// window backdrop, as it does in System Settings and the glyph strip.
    /// Fades the panel in only on a fresh presentation, so repeated state
    /// renders do not re-animate it. Respects the global animation switch.
    func present(_ panel: NSPanel) {
        guard allowsPresentation else {
            panel.contentView?.layoutSubtreeIfNeeded()
            return
        }
        PerfLog.mark("hud-present")
        guard !panel.isVisible else {
            panel.orderFrontRegardless()
            return
        }
        // No reattach here: switching a visible panel to .moveToActiveSpace makes
        // the window server animate a space change while the HUD opens. Panels are
        // already .canJoinAllSpaces, so a fresh order-front lands on the current
        // space; reattach runs only after a real space change.
        // NSAnimationContext needs a running app; unit tests create windows but
        // do not spin an app event loop, so animate only in the real app.
        guard PanelPresenter.canAnimate(currentConfig.hudAnimationsEnabled) else {
            presenter.present(panel, duration: 0, animated: false)
            return
        }
        let target = panel.frame
        let duration = currentConfig.hudAnimationStyle.duration(speed: currentConfig.hudAnimationSpeed)
        if let scale = currentConfig.hudEntranceStyle.contentScale {
            presentScaled(panel, target: target, scale: scale, duration: duration)
            return
        }
        let start = entranceFrame(currentConfig.hudEntranceStyle, for: panel) ?? target
        panel.alphaValue = 0
        panel.setFrame(start, display: false)
        panel.orderFrontRegardless()
        NSAnimationContext.runAnimationGroup { context in
            context.duration = duration
            panel.animator().setFrame(target, display: true)
            panel.animator().alphaValue = 1
        }
    }

    func dismiss(_ panel: NSPanel) {
        guard panel.isVisible, currentConfig.hudAnimationsEnabled, NSApp != nil, NSApp.isRunning,
            !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion else {
            panel.orderOut(nil)
            return
        }
        let target = panel.frame
        let duration = currentConfig.hudAnimationStyle.duration(speed: currentConfig.hudAnimationSpeed)
        if let scale = currentConfig.hudEntranceStyle.contentScale {
            dismissScaled(panel, target: target, scale: scale, duration: duration)
            return
        }
        let end = entranceFrame(currentConfig.hudEntranceStyle, for: panel) ?? target
        NSAnimationContext.runAnimationGroup { context in
            context.duration = duration
            panel.animator().setFrame(end, display: true)
            panel.animator().alphaValue = 0
        } completionHandler: {
            panel.orderOut(nil)
            panel.setFrame(target, display: false)
            panel.alphaValue = 1
        }
    }

    /// Scales the drawn content instead of resizing the window. A window frame
    /// animation does not re-lay-out the SwiftUI grid every step, so the grid is
    /// clipped and appears to slide while the window grows. A style that starts
    /// above 100% paints its panel larger for the first frame, so the oversized
    /// content is not clipped either.
    private func presentScaled(_ panel: NSPanel, target: CGRect, scale: CGFloat, duration: CFTimeInterval) {
        let windowFrame = spreadFrame(target, scale: scale)
        panel.alphaValue = 0
        panel.setFrame(windowFrame, display: false)
        if let container = panel.contentView as? HUDGlassContainerView {
            container.contentSize = target.size
            container.needsLayout = true
        }
        panel.setContentScale(scale)
        panel.orderFrontRegardless()
        animateContentScale(panel, to: 1, duration: duration)
        if windowFrame != target {
            NSAnimationContext.runAnimationGroup { context in
                context.duration = duration
                context.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
                panel.animator().setFrame(target, display: true)
            }
        }
        NSAnimationContext.runAnimationGroup { context in
            context.duration = duration
            panel.animator().alphaValue = 1
        }
    }

    private func dismissScaled(_ panel: NSPanel, target: CGRect, scale: CGFloat, duration: CFTimeInterval) {
        let windowFrame = spreadFrame(target, scale: scale)
        animateContentScale(panel, to: scale, duration: duration)
        NSAnimationContext.runAnimationGroup({ context in
            context.duration = duration
            context.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
            panel.animator().setFrame(windowFrame, display: true)
            panel.animator().alphaValue = 0
        }, completionHandler: {
            panel.orderOut(nil)
            panel.setFrame(target, display: false)
            panel.setContentScale(1)
            panel.alphaValue = 1
        })
    }

    /// Window frame that holds a scaled-up content view without clipping it.
    private func spreadFrame(_ frame: CGRect, scale: CGFloat) -> CGRect {
        let spread = max(scale, 1)
        let dx = frame.width * (spread - 1) / 2
        let dy = frame.height * (spread - 1) / 2
        return frame.insetBy(dx: -dx, dy: -dy)
    }

    private func animateContentScale(_ panel: NSPanel, to scale: CGFloat, duration: CFTimeInterval) {
        guard let layer = panel.contentView?.layer else {
            panel.setContentScale(scale)
            return
        }
        let from = layer.transform
        panel.setContentScale(scale)
        let animation = CABasicAnimation(keyPath: "transform")
        animation.fromValue = from
        animation.toValue = layer.transform
        animation.duration = duration
        animation.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
        layer.add(animation, forKey: "hudEntranceScale")
    }

    /// Frame the panel animates from or to for an entrance style. `nil` means
    /// the style does not move the frame: fade and the scaling entrances.
    func entranceFrame(_ style: HUDEntranceStyle, for panel: NSPanel) -> CGRect? {
        guard let screen = panel.screen ?? NSScreen.main else { return nil }
        let frame = panel.frame
        let area = screen.frame
        switch style {
        case .fade:
            return nil
        case .slideFromLeft:
            return frame.offsetBy(dx: area.minX - frame.maxX, dy: 0)
        case .slideFromRight:
            return frame.offsetBy(dx: area.maxX - frame.minX, dy: 0)
        case .slideFromTop:
            return frame.offsetBy(dx: 0, dy: area.maxY - frame.minY)
        case .slideFromBottom:
            return frame.offsetBy(dx: 0, dy: area.minY - frame.maxY)
        case .scale, .grow, .contract:
            return nil
        }
    }

    func installContent(_ hostingView: NSView, in panel: NSPanel, size: CGSize) {
        let container: HUDGlassContainerView
        if let existing = panel.contentView as? HUDGlassContainerView {
            container = existing
        } else {
            container = HUDGlassContainerView()
            panel.contentView = container
        }
        container.configure(hosting: hostingView, size: size, appearance: hudGlassAppearance)
    }

    func makeGridView(
        state: GridState,
        hoveredCell: Int?,
        spaceIndices: [Int]? = nil
    ) -> GridView {
        // One captured value per render feeds the theme and the dark variants,
        // so they cannot disagree. Only Auto reads the system appearance; a
        // pinned mode never touches NSApp (see captureSystemAppearance).
        let effectiveThemeName = currentConfig.effectiveThemeName(systemDark: resolvedSystemDark)
        return GridView(state: state, hoveredCell: hoveredCell, hoverState: hoverState, numberState: numberState, noticeState: noticeState, onSelect: { [weak self] index in
            guard let self else { return }
            self.startCellClickMonitor()
            self.handleCellClick(index, action: self.currentConfig.hudLeftClickAction)
        }, uiScale: currentConfig.uiScale,
           isDark: currentConfig.mode.usesDark(systemDark: resolvedSystemDark),
           resolvedTheme: themeStore.named(effectiveThemeName), spaceIndices: spaceIndices,
           usesNativeGlass: Self.nativeGlassAvailable && currentConfig.backgroundStyle == .glass,
           hudAnimation: currentConfig.hudAnimationsEnabled
               && !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
               ? currentConfig.hudAnimationStyle.animation(speed: currentConfig.hudAnimationSpeed)
               : nil,
           focusedSpaceTransition: currentConfig.hudSpaceTransition,
           onSpaceDrop: onSpaceDrop,
           onWindowDrop: onWindowDrop,
           onDragActive: onDragActive,
           onSpaceDragStart: onSpaceDragStart,
           onWindowDragStart: onWindowDragStart)
    }

    func cellFrames(for cells: [Int], in panel: NSPanel) -> [(spaceIndex: Int, frame: CGRect)] {
        ScreenContext.cellFrames(
            for: cells,
            panelFrame: panel.frame,
            config: currentConfig,
            quartzMaxY: quartzMainScreenFrame.maxY
        )
    }
}

private extension NSPanel {
    /// Scales the drawn content about its centre. The window frame stays put, so
    /// the grid is not re-laid-out while the scale animates.
    func setContentScale(_ scale: CGFloat) {
        guard let view = contentView else { return }
        view.wantsLayer = true
        guard let layer = view.layer else { return }
        let size = view.bounds.size
        let dx = size.width * (1 - scale) / 2
        let dy = size.height * (1 - scale) / 2
        layer.transform = CATransform3DMakeAffineTransform(
            CGAffineTransform(scaleX: scale, y: scale).translatedBy(x: dx / scale, y: dy / scale)
        )
    }
}
