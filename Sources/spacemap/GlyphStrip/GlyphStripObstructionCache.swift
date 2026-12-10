import CoreGraphics
import Foundation

/// Menu bar furniture cached for the strip's current screen and anchor, so a
/// drag or a repaint does not read Accessibility and the window list on every
/// frame pass.
final class GlyphStripObstructionCache {
    /// One measurement pass: the front app's menu edge and the status-item edge
    /// past it. Both nil means nothing could be measured.
    struct Measurement: Equatable {
        let menuEndX: CGFloat?
        let statusItemsX: CGFloat?
    }

    /// Half a second: dragging the strip applies a frame per mouse event, and
    /// neither the menus nor the items can move that fast.
    static let maxAge: TimeInterval = 0.5
    /// The overlay timer re-applies the frame once the cache is a second old, so
    /// an item that appeared or vanished while the strip sat idle cannot stick
    /// until the next yabai signal.
    static let staleAge: TimeInterval = 1

    /// What a cached status-item reading depends on.
    private struct ItemsKey: Equatable {
        let screenFrame: CGRect
        /// Where status-item measurement starts. It folds the anchor position and
        /// the measured menu edge into the key, so switching position inside
        /// `maxAge` measures again instead of reusing the previous anchor's
        /// result.
        let afterX: CGFloat
        /// The row height bounds what counts as a status item, so a row resize
        /// re-measures instead of reusing the previous height's reading.
        let barHeight: CGFloat
        /// The bar's top edge in window-server coordinates, derived from the
        /// main display's height. A main-display resize moves that edge under
        /// an unchanged secondary frame, so it belongs in the key: the
        /// y-filtered reading must not outlive the geometry it was filtered by.
        let quartzTop: CGFloat
    }

    private let now: () -> Date
    private let readMenuEndX: (CGRect) -> CGFloat?
    private let readStatusItemsX: (_ afterX: CGFloat, _ screenFrame: CGRect, _ barHeight: CGFloat, _ quartzTop: CGFloat) -> CGFloat?
    private let quartzTop: (CGRect) -> CGFloat

    private var menuScreen: CGRect?
    private var menuValue: CGFloat?
    private var menuMeasuredAt = Date.distantPast

    private var itemsKey: ItemsKey?
    private var itemsValue: CGFloat?
    private var itemsMeasuredAt = Date.distantPast
    /// False until the first measurement. A cache that never measured -- free
    /// placement never calls `measurement` -- is not stale, so the idle timer
    /// cannot spin a frame pass that measures nothing, forever.
    private var hasMeasured = false

    init(
        now: @escaping () -> Date = Date.init,
        menuEndX: @escaping (CGRect) -> CGFloat? = { GlyphStripMenuBarMeasurement.menuEndX(screenFrame: $0) },
        statusItemsX: @escaping (_ afterX: CGFloat, _ screenFrame: CGRect, _ barHeight: CGFloat, _ quartzTop: CGFloat) -> CGFloat? = {
            GlyphStripMenuBarMeasurement.statusItemsStartX(
                afterX: $0,
                screenFrame: $1,
                barHeight: $2,
                quartzTop: $3
            )
        },
        quartzTop: @escaping (CGRect) -> CGFloat = {
            ScreenContext.mainScreenFrame().maxY - $0.maxY
        }
    ) {
        self.now = now
        self.readMenuEndX = menuEndX
        self.readStatusItemsX = statusItemsX
        self.quartzTop = quartzTop
    }

    /// Menu edge and status-item edge for `geometry`, each read at most once per
    /// `maxAge`.
    func measurement(
        geometry: GlyphStrip.MenuBarGeometry,
        screenFrame: CGRect,
        barHeight: CGFloat
    ) -> Measurement {
        let timestamp = now()
        let menuEndX = menuEndX(for: screenFrame, at: timestamp)
        let afterX = geometry.searchStartX(menuEndX: menuEndX)
        return Measurement(
            menuEndX: menuEndX,
            statusItemsX: statusItemsX(
                for: ItemsKey(screenFrame: screenFrame, afterX: afterX, barHeight: barHeight, quartzTop: quartzTop(screenFrame)),
                at: timestamp
            )
        )
    }

    /// True once the oldest reading is `staleAge` old, so the caller runs the
    /// frame pass again and measures. The oldest governs: a fresh status-item
    /// reading must not let a stale menu edge ride along to twice the age.
    /// Never-measured (and just-cleared) caches are not stale; invalidation
    /// re-applies the frame itself instead of relying on this poll.
    func isStale(at timestamp: Date? = nil) -> Bool {
        guard hasMeasured else { return false }
        let current = timestamp ?? now()
        return current.timeIntervalSince(min(menuMeasuredAt, itemsMeasuredAt)) >= Self.staleAge
    }

    /// Drops every reading. The next measurement re-reads both sources.
    func clear() {
        menuScreen = nil
        menuValue = nil
        menuMeasuredAt = .distantPast
        itemsKey = nil
        itemsValue = nil
        itemsMeasuredAt = .distantPast
        hasMeasured = false
    }

    private func menuEndX(for screenFrame: CGRect, at timestamp: Date) -> CGFloat? {
        if menuScreen == screenFrame, timestamp.timeIntervalSince(menuMeasuredAt) < Self.maxAge {
            return menuValue
        }
        menuScreen = screenFrame
        menuValue = readMenuEndX(screenFrame)
        menuMeasuredAt = timestamp
        hasMeasured = true
        return menuValue
    }

    private func statusItemsX(for key: ItemsKey, at timestamp: Date) -> CGFloat? {
        if itemsKey == key, timestamp.timeIntervalSince(itemsMeasuredAt) < Self.maxAge {
            return itemsValue
        }
        itemsKey = key
        itemsValue = readStatusItemsX(key.afterX, key.screenFrame, key.barHeight, key.quartzTop)
        itemsMeasuredAt = timestamp
        hasMeasured = true
        return itemsValue
    }
}