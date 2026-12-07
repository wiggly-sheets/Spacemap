import AppKit
import CoreGraphics

/// Window-server overlap checks shared by the HUD and the glyph strip: does
/// another app's window cover a given AppKit screen rect?
extension ScreenContext {
    /// True when another app's normal window covers most of `frame` (AppKit
    /// coordinates). Window-server bounds are Quartz (top-left origin), so the
    /// frame is flipped through the main display before comparing. Reused for
    /// the strip's "hide behind windows" option, where an app fills the display
    /// without the native fullscreen flag.
    static func windowCovers(
        _ frame: CGRect,
        windows: [[String: Any]]? = nil,
        quartzMaxY: CGFloat? = nil,
        collisionRatio: CGFloat = 0.5
    ) -> Bool {
        guard !frame.isEmpty else { return false }
        let list = windows ?? (CGWindowListCopyWindowInfo(
            [.optionOnScreenOnly, .excludeDesktopElements],
            kCGNullWindowID
        ) as? [[String: Any]] ?? [])
        let ownPID = Int(ProcessInfo.processInfo.processIdentifier)
        let maxY = quartzMaxY ?? mainScreenFrame().maxY
        let quartz = CGRect(
            x: frame.minX,
            y: maxY - frame.maxY,
            width: frame.width,
            height: frame.height
        )
        let area = frame.width * frame.height
        for window in list {
            guard let owner = window[kCGWindowOwnerPID as String] as? Int, owner != ownPID,
                  let layer = window[kCGWindowLayer as String] as? Int, layer == 0,
                  let raw = window[kCGWindowBounds as String] as? [String: Any],
                  let bounds = CGRect(dictionaryRepresentation: raw as CFDictionary) else {
                continue
            }
            let overlap = bounds.intersection(quartz)
            guard !overlap.isNull, overlap.width * overlap.height >= area * collisionRatio else { continue }
            return true
        }
        return false
    }

    /// True while the pointer rests against the top edge of `screenFrame`, the
    /// gesture that reveals an auto-hidden menu bar. The strip uses it to show
    /// itself over a covering window on request.
    static func pointerRevealsStrip(
        screenFrame: CGRect,
        pointer: CGPoint = NSEvent.mouseLocation,
        height: CGFloat = 5
    ) -> Bool {
        guard !screenFrame.isEmpty else { return false }
        return pointer.x >= screenFrame.minX
            && pointer.x <= screenFrame.maxX
            && pointer.y >= screenFrame.maxY - height
            && pointer.y <= screenFrame.maxY
    }
}
