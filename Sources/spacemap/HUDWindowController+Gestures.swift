import AppKit

extension HUDWindowController {
    func setupGestureLaunch() {
        gestureMonitor.onLaunch = { [weak self] in self?.toggle() }
        gestureMonitor.onStep = { [weak self] direction in
            self?.navigate(direction: direction > 0 ? .right : .left)
        }
        gestureMonitor.onStepRow = { [weak self] direction in
            self?.navigate(direction: direction > 0 ? .down : .up)
        }
        gestureMonitor.isHUDVisible = { [weak self] in self?.isVisible ?? false }
        gestureMonitor.isPointInHUD = { [weak self] point in
            guard let self else { return false }
            if self.hudDisplay.panel?.frame.contains(point) == true { return true }
            return self.hudDisplay.displayPanels.values.contains { $0.frame.contains(point) }
        }
        gestureMonitor.start()
        updateGestureConfig()
    }

    func updateGestureConfig() {
        gestureMonitor.isLaunchEnabled = config.hudSwipeLaunch != .off
        gestureMonitor.launchModifier = config.hudSwipeModifier
        gestureMonitor.isInverted = config.hudSwipeInverted
        gestureMonitor.sensitivity = config.hudSwipeSensitivity
    }
}
