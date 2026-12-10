import AppKit
import ApplicationServices
import CoreGraphics

/// Menu bar furniture the glyph strip must not paint over: the front app's menu
/// titles on the left, other apps' status items on the right.
///
/// One authoritative source per side. Status items come from Accessibility's
/// hit-tested extras-menu-bar enumeration, which knows which items are really
/// drawn; the window-server list only answers when Accessibility cannot
/// enumerate at all. The two used to be merged by minimum, which pulled the clip
/// left onto hidden items Accessibility had correctly excluded and hid the
/// disagreement instead of naming it.
enum GlyphStripMenuBarMeasurement {
    // MARK: - Tolerances

    /// Status item windows sit at `NSWindow.Level.statusBar` (25); accept one
    /// level below so an item drawn just under the bar still counts.
    static let statusItemLayerFloor = NSWindow.Level.statusBar.rawValue - 1
    /// Narrower than this is a divider or a dot, not a status item window.
    static let minimumStatusItemWidth: CGFloat = 20
    /// A window spanning most of the bar is an overlay, not an item beside the
    /// menus.
    static let maximumStatusItemWidthFraction: CGFloat = 0.9
    /// An item may be a few points taller than the bar itself.
    static let statusItemHeightTolerance: CGFloat = 8
    /// How far an item's top edge may sit from the bar's top edge.
    static let statusItemTopTolerance: CGFloat = 4
    /// An item may report an edge a couple of points outside its display.
    static let screenBoundsSlack: CGFloat = 2
    /// A menu-title end at or left of this is an app that reports no menus.
    static let minimumMenuEndX: CGFloat = 1
    /// A busy app makes an Accessibility read wait; cap it so a frame update
    /// cannot stall the strip.
    static let frontAppAXTimeout: Float = 0.25
    /// Every menu bar app's extras bar is read on each measurement, so keep each
    /// read short.
    static let statusItemAXTimeout: Float = 0.05

    // MARK: - Sources

    /// One status item Accessibility found in an app's extras menu bar.
    struct StatusItemCandidate: Equatable {
        let frame: CGRect
        let ownerPID: pid_t
    }

    /// Everything that touches Accessibility or the window server, so tests can
    /// fake both paths without a live menu bar.
    struct Providers {
        var isTrusted: () -> Bool
        /// Menu-title frames of the front app, or nil when they cannot be read.
        var frontAppMenuFrames: () -> [CGRect]?
        /// Candidates from the running apps' extras menu bars. Nil when
        /// Accessibility could not enumerate: no permission, or any one app failed to answer.
        /// An empty array means it did enumerate and found nothing, which is an
        /// answer, not a failure.
        var statusItemCandidates: () -> [StatusItemCandidate]?
        /// True when the window server hit-tests this item's centre to its owner
        /// (or to Spacemap). A hidden item keeps a stale frame, and clipping on
        /// it would hide the strip for no reason.
        var isStatusItemDrawn: (StatusItemCandidate) -> Bool
        /// Window-server list, read only when Accessibility cannot enumerate.
        var windowList: () -> [[String: Any]]
    }

    // MARK: - Measurement

    /// Right edge of the front app's menu titles, or nil when they cannot be
    /// read. Accessibility reports one menu bar, in desktop coordinates, so its x
    /// only lines up with the display that starts at the origin.
    static func menuEndX(
        screenFrame: CGRect,
        providers: Providers = .live
    ) -> CGFloat? {
        guard screenFrame.origin == .zero, providers.isTrusted() else { return nil }
        guard let frames = providers.frontAppMenuFrames() else { return nil }
        let endX = frames.map(\.maxX).max() ?? 0
        return endX > minimumMenuEndX ? endX : nil
    }

    /// Left edge of the leftmost status item past `afterX` on `screenFrame`, or
    /// nil when nothing sits there.
    ///
    /// `quartzTop` is the bar's top edge in the window server's top-left
    /// coordinates; nil derives it from the main display.
    static func statusItemsStartX(
        afterX: CGFloat,
        screenFrame: CGRect,
        barHeight: CGFloat,
        quartzTop: CGFloat? = nil,
        providers: Providers = .live
    ) -> CGFloat? {
        let top = quartzTop ?? (ScreenContext.mainScreenFrame().maxY - screenFrame.maxY)
        if let candidates = providers.statusItemCandidates() {
            return statusItemsStartX(
                candidates: candidates,
                afterX: afterX,
                screenFrame: screenFrame,
                barTopQuartz: top,
                barHeight: barHeight,
                isDrawn: providers.isStatusItemDrawn
            )
        }
        return windowStatusItemsStartX(
            windows: providers.windowList(),
            exclusionPID: Int(ProcessInfo.processInfo.processIdentifier),
            screenFrame: screenFrame,
            barHeight: barHeight,
            quartzTop: top,
            afterX: afterX
        )
    }

    /// Candidates from one extras-bar read per app. Nil when ANY app failed to
    /// answer: a partial enumeration is not authoritative, because the busy app
    /// may own a drawn item the strip must not paint over. An app with no extras
    /// bar answers with an empty frame list, which is an answer, not a failure.
    static func combinedCandidates(
        _ results: [(ownerPID: pid_t, frames: [CGRect]?)]
    ) -> [StatusItemCandidate]? {
        guard results.allSatisfy({ $0.frames != nil }) else { return nil }
        return results.flatMap { result in
            (result.frames ?? []).map {
                StatusItemCandidate(frame: $0, ownerPID: result.ownerPID)
            }
        }
    }

    /// Pure filter over Accessibility's candidates: an item counts when it starts
    /// past `afterX`, still touches this display's menu bar row, and is really
    /// drawn. Only a nearer candidate can improve on what is already leftmost.
    /// `barTopQuartz` is the row's top edge in the window server's top-left
    /// coordinates, so an item on a vertically stacked display cannot clip this
    /// display's strip by x alone.
    static func statusItemsStartX(
        candidates: [StatusItemCandidate],
        afterX: CGFloat,
        screenFrame: CGRect,
        barTopQuartz: CGFloat,
        barHeight: CGFloat,
        isDrawn: (StatusItemCandidate) -> Bool
    ) -> CGFloat? {
        var leftmost: CGFloat?
        for candidate in candidates {
            let frame = candidate.frame
            // Accessibility coordinates are global, so an item on another display
            // must not clip this display's strip.
            guard frame.minX > afterX,
                  frame.minX >= screenFrame.minX - screenBoundsSlack,
                  frame.minX < screenFrame.maxX,
                  frame.minY < barTopQuartz + barHeight + statusItemTopTolerance,
                  frame.maxY > barTopQuartz - statusItemTopTolerance,
                  frame.minX < leftmost ?? .greatestFiniteMagnitude,
                  isDrawn(candidate) else { continue }
            leftmost = frame.minX
        }
        return leftmost
    }

    /// Pure filter over a window list, the fallback source. Status items are the
    /// small windows that sit in the bar's row at a high window level; app
    /// windows below the bar and full-width overlays are ignored.
    static func windowStatusItemsStartX(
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
                  let layer = window[kCGWindowLayer as String] as? Int, layer >= statusItemLayerFloor,
                  let raw = window[kCGWindowBounds as String] as? [String: Any],
                  let bounds = CGRect(dictionaryRepresentation: raw as CFDictionary),
                  bounds.width > minimumStatusItemWidth,
                  bounds.width < screenFrame.width * maximumStatusItemWidthFraction,
                  bounds.height <= barHeight + statusItemHeightTolerance,
                  abs(bounds.minY - quartzTop) <= statusItemTopTolerance,
                  bounds.minX > afterX,
                  bounds.minX >= screenFrame.minX - screenBoundsSlack,
                  bounds.maxX <= screenFrame.maxX + screenBoundsSlack else { continue }
            leftmost = min(leftmost ?? bounds.minX, bounds.minX)
        }
        return leftmost
    }
}

// MARK: - Live providers

extension GlyphStripMenuBarMeasurement.Providers {
    /// The real Accessibility and window-server reads.
    static var live: GlyphStripMenuBarMeasurement.Providers {
        GlyphStripMenuBarMeasurement.Providers(
            isTrusted: { SystemPermissions.hasAccessibility },
            frontAppMenuFrames: { frontAppMenuFrames() },
            statusItemCandidates: { statusItemCandidates() },
            isStatusItemDrawn: { isStatusItemDrawn($0) },
            windowList: {
                CGWindowListCopyWindowInfo(
                    [.optionOnScreenOnly, .excludeDesktopElements],
                    kCGNullWindowID
                ) as? [[String: Any]] ?? []
            }
        )
    }

    /// Menu titles of the app in front. Nil when Spacemap itself is frontmost or
    /// the app reports no menu bar.
    private static func frontAppMenuFrames() -> [CGRect]? {
        let ownPID = ProcessInfo.processInfo.processIdentifier
        guard let app = NSWorkspace.shared.frontmostApplication,
              app.processIdentifier != ownPID else { return nil }
        let element = AXUIElementCreateApplication(app.processIdentifier)
        AXUIElementSetMessagingTimeout(element, GlyphStripMenuBarMeasurement.frontAppAXTimeout)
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
        return children.compactMap(menuItemFrame)
    }

    /// Status items of every menu bar app. Nil when Accessibility could not
    /// enumerate completely -- no permission, or any one app failed to answer --
    /// so the window list stays the only source. A partial enumeration is not an
    /// answer: the app that timed out may own a drawn item.
    private static func statusItemCandidates() -> [GlyphStripMenuBarMeasurement.StatusItemCandidate]? {
        guard SystemPermissions.hasAccessibility else { return nil }
        let ownPID = ProcessInfo.processInfo.processIdentifier
        // Only menu bar apps carry an extras bar; touching every app would pay an
        // Accessibility round trip for nothing.
        let apps = NSWorkspace.shared.runningApplications.filter {
            $0.processIdentifier != ownPID && $0.activationPolicy == .accessory
        }
        let results = apps.map {
            (ownerPID: $0.processIdentifier, frames: extrasBarItems($0.processIdentifier))
        }
        return GlyphStripMenuBarMeasurement.combinedCandidates(results)
    }

    /// Frames of one app's extras-bar items. Nil when the read failed; an empty
    /// array when the app has no extras bar at all.
    private static func extrasBarItems(_ pid: pid_t) -> [CGRect]? {
        let element = AXUIElementCreateApplication(pid)
        AXUIElementSetMessagingTimeout(element, GlyphStripMenuBarMeasurement.statusItemAXTimeout)
        var barRef: CFTypeRef?
        let status = AXUIElementCopyAttributeValue(
            element,
            kAXExtrasMenuBarAttribute as CFString,
            &barRef
        )
        // An app without a status item has no extras bar; that is an answer.
        if status == .attributeUnsupported || status == .noValue { return [] }
        guard status == .success, let barRef, CFGetTypeID(barRef) == AXUIElementGetTypeID() else {
            return nil
        }
        var childrenRef: CFTypeRef?
        guard AXUIElementCopyAttributeValue(
            unsafeDowncast(barRef, to: AXUIElement.self),
            kAXChildrenAttribute as CFString,
            &childrenRef
        ) == .success,
        let children = childrenRef as? [AXUIElement] else { return nil }
        return children.compactMap(menuItemFrame)
    }

    /// Whether the window server hit-tests the item's centre to its owner. A hit
    /// on Spacemap itself means the strip already covers that point, so the item
    /// stays a blocker.
    private static func isStatusItemDrawn(
        _ candidate: GlyphStripMenuBarMeasurement.StatusItemCandidate
    ) -> Bool {
        var hitRef: AXUIElement?
        guard AXUIElementCopyElementAtPosition(
            AXUIElementCreateSystemWide(),
            Float(candidate.frame.midX),
            Float(candidate.frame.midY),
            &hitRef
        ) == .success,
        let hitRef else { return false }
        var hitPID: pid_t = 0
        guard AXUIElementGetPid(hitRef, &hitPID) == .success else { return false }
        let ownPID = ProcessInfo.processInfo.processIdentifier
        return hitPID == candidate.ownerPID || hitPID == ownPID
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
}