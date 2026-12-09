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
        let endX = children.compactMap(menuItemMaxX).max() ?? 0
        return endX > 1 ? endX : nil
    }

    private static func menuItemMaxX(_ item: AXUIElement) -> CGFloat? {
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
        return origin.x + size.width
    }

    /// Left edge of the leftmost menu-bar-level window on `screenFrame` — where
    /// the status items begin. Nil when the bar is empty.
    static func menuBarStatusItemsStartX(
        screenFrame: CGRect,
        barHeight: CGFloat,
        windows: [[String: Any]]? = nil
    ) -> CGFloat? {
        guard !screenFrame.isEmpty else { return nil }
        let list = windows ?? (CGWindowListCopyWindowInfo(
            [.optionOnScreenOnly, .excludeDesktopElements],
            kCGNullWindowID
        ) as? [[String: Any]] ?? [])
        return statusItemsStartX(
            windows: list,
            exclusionPID: Int(ProcessInfo.processInfo.processIdentifier),
            screenFrame: screenFrame,
            barHeight: barHeight,
            quartzTop: mainScreenFrame().maxY - screenFrame.maxY
        )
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
        quartzTop: CGFloat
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
                  bounds.minX >= screenFrame.minX - 2,
                  bounds.maxX <= screenFrame.maxX + 2 else { continue }
            leftmost = min(leftmost ?? bounds.minX, bounds.minX)
        }
        return leftmost
    }
}
