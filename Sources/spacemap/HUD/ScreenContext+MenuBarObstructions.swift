import AppKit
import ApplicationServices
import CoreGraphics

/// Menu bar furniture the glyph strip must not paint over: the front app's menu
/// titles on the left and other apps' menu-bar-level windows on the right.
/// Measurement only; `GlyphStrip.obstructionInterval` does the arithmetic.
extension ScreenContext {
    /// Right edge of the front app's menu titles. Nil when Accessibility is not
    /// granted, Spacemap itself is frontmost, or the app reports no menus.
    static func menuBarMenuEndX(ownPID: pid_t = ProcessInfo.processInfo.processIdentifier) -> CGFloat? {
        guard SystemPermissions.hasAccessibility else { return nil }
        guard let app = NSWorkspace.shared.frontmostApplication,
              app.processIdentifier != ownPID else { return nil }
        let element = AXUIElementCreateApplication(app.processIdentifier)
        // A busy app makes an Accessibility read wait. Cap it so a frame update
        // cannot stall the strip.
        AXUIElementSetMessagingTimeout(element, 0.25)
        var barRef: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, kAXMenuBarAttribute as CFString, &barRef) == .success,
              let barRef,
              CFGetTypeID(barRef) == AXUIElementGetTypeID() else { return nil }
        var childrenRef: CFTypeRef?
        guard AXUIElementCopyAttributeValue(
            unsafeDowncast(barRef, to: AXUIElement.self),
            kAXChildrenAttribute as CFString,
            &childrenRef
        ) == .success,
        let children = childrenRef as? [AXUIElement] else { return nil }
        let endX = children.compactMap(menuItemFrame).map(\.maxX).max() ?? 0
        return endX > 1 ? endX : nil
    }

    private static func menuItemFrame(_ item: AXUIElement) -> CGRect? {
        var positionRef: CFTypeRef?
        var sizeRef: CFTypeRef?
        guard AXUIElementCopyAttributeValue(item, kAXPositionAttribute as CFString, &positionRef) == .success,
              AXUIElementCopyAttributeValue(item, kAXSizeAttribute as CFString, &sizeRef) == .success,
              let positionRef, let sizeRef,
              CFGetTypeID(positionRef) == AXValueGetTypeID(),
              CFGetTypeID(sizeRef) == AXValueGetTypeID() else { return nil }
        var origin = CGPoint.zero
        var size = CGSize.zero
        guard AXValueGetValue(unsafeDowncast(positionRef, to: AXValue.self), .cgPoint, &origin),
              AXValueGetValue(unsafeDowncast(sizeRef, to: AXValue.self), .cgSize, &size) else { return nil }
        return CGRect(origin: origin, size: size)
    }

    /// Left edge of the leftmost menu-bar-level window on `screenFrame` that
    /// starts right of `afterX` — where the free bar stretch ends. Nil when no
    /// such window is there. Windows left of `afterX` are the strip's own side
    /// of the bar, so another overlay parked there is not an obstruction.
    static func menuBarStatusItemsStartX(
        screenFrame: CGRect,
        barHeight: CGFloat,
        afterX: CGFloat,
        windows: [[String: Any]]? = nil
    ) -> CGFloat? {
        guard !screenFrame.isEmpty else { return nil }
        let list = windows ?? (CGWindowListCopyWindowInfo(
            [.optionOnScreenOnly, .excludeDesktopElements],
            kCGNullWindowID
        ) as? [[String: Any]] ?? [])
        let windowStart = statusItemsStartX(
            windows: list,
            exclusionPID: Int(ProcessInfo.processInfo.processIdentifier),
            screenFrame: screenFrame,
            barHeight: barHeight,
            quartzTop: mainScreenFrame().maxY - screenFrame.maxY,
            afterX: afterX
        )
        let itemStart = menuBarStatusItemsAXStartX(afterX: afterX, screenFrame: screenFrame)
        switch (windowStart, itemStart) {
        case let (window?, item?): return min(window, item)
        case let (window?, nil): return window
        case let (nil, item?): return item
        case (nil, nil): return nil
        }
    }

    /// Left edge of the leftmost status item owned by another menu bar app.
    /// macOS draws the system's own items inside the window server's bar, so
    /// they are not separate windows; each owning app exposes its items through
    /// its extras menu bar, which is the only readable position. Nil when
    /// Accessibility is not granted.
    static func menuBarStatusItemsAXStartX(
        afterX: CGFloat,
        screenFrame: CGRect,
        ownPID: pid_t = ProcessInfo.processInfo.processIdentifier
    ) -> CGFloat? {
        guard SystemPermissions.hasAccessibility else { return nil }
        var leftmost: CGFloat?
        for app in NSWorkspace.shared.runningApplications {
            // Only menu bar apps carry an extras bar; touching every app would
            // pay an Accessibility round trip for nothing.
            guard app.processIdentifier != ownPID, app.activationPolicy == .accessory else { continue }
            let element = AXUIElementCreateApplication(app.processIdentifier)
            // A busy app must not stall the strip's frame update.
            AXUIElementSetMessagingTimeout(element, 0.05)
            var barRef: CFTypeRef?
            guard AXUIElementCopyAttributeValue(element, kAXExtrasMenuBarAttribute as CFString, &barRef) == .success,
                  let barRef, CFGetTypeID(barRef) == AXUIElementGetTypeID() else { continue }
            var childrenRef: CFTypeRef?
            guard AXUIElementCopyAttributeValue(
                unsafeDowncast(barRef, to: AXUIElement.self),
                kAXChildrenAttribute as CFString,
                &childrenRef
            ) == .success,
            let children = childrenRef as? [AXUIElement] else { continue }
            for child in children {
                // Accessibility coordinates are global, so an item on another
                // display must not clip this display's strip.
                guard let frame = menuItemFrame(child), frame.minX > afterX,
                      frame.minX >= screenFrame.minX - 2, frame.minX < screenFrame.maxX
                else { continue }
                // Only a nearer candidate can improve on what we have.
                guard frame.minX < leftmost ?? .greatestFiniteMagnitude else { continue }
                guard statusItemIsDrawn(frame, ownerPID: app.processIdentifier, ownPID: ownPID) else { continue }
                leftmost = frame.minX
            }
        }
        return leftmost
    }

    /// A hidden status item keeps a stale position in its app's extras bar, so
    /// a frame alone can point at empty bar and clip the strip short. Asking the
    /// window server which element sits at the item's centre keeps only items
    /// that are really drawn. A hit on Spacemap itself means the strip already
    /// covers that point, so the item stays a blocker.
    private static func statusItemIsDrawn(_ frame: CGRect, ownerPID: pid_t, ownPID: pid_t) -> Bool {
        var hitRef: AXUIElement?
        guard AXUIElementCopyElementAtPosition(
            AXUIElementCreateSystemWide(),
            Float(frame.midX),
            Float(frame.midY),
            &hitRef
        ) == .success,
        let hitRef else { return false }
        var hitPID: pid_t = 0
        guard AXUIElementGetPid(hitRef, &hitPID) == .success else { return false }
        return hitPID == ownerPID || hitPID == ownPID
    }

    /// Pure filter over a window list. Status items are the small windows that
    /// sit in the bar's row at a high window level; app windows below the bar
    /// and full-width overlays are ignored. `quartzTop` is the bar's top edge in
    /// the window server's top-left coordinates.
    static func statusItemsStartX(
        windows: [[String: Any]],
        exclusionPID: Int,
        screenFrame: CGRect,
        barHeight: CGFloat,
        quartzTop: CGFloat,
        afterX: CGFloat
    ) -> CGFloat? {
        var leftmost: CGFloat?
        for window in windows {
            guard let owner = window[kCGWindowOwnerPID as String] as? Int, owner != exclusionPID,
                  let layer = window[kCGWindowLayer as String] as? Int, layer >= 24,
                  let raw = window[kCGWindowBounds as String] as? [String: Any],
                  let bounds = CGRect(dictionaryRepresentation: raw as CFDictionary),
                  bounds.width > 20,
                  bounds.width < screenFrame.width * 0.9,
                  bounds.height <= barHeight + 8,
                  abs(bounds.minY - quartzTop) <= 4,
                  bounds.minX > afterX,
                  bounds.minX >= screenFrame.minX - 2,
                  bounds.maxX <= screenFrame.maxX + 2 else { continue }
            leftmost = min(leftmost ?? bounds.minX, bounds.minX)
        }
        return leftmost
    }
}
