import AppKit
import Foundation

extension GlyphStrip {
    // MARK: - Placement

    struct Backdrop: Equatable {
        let rect: CGRect
        /// Already capped to half the rect's height, so a big configured
        /// radius renders as a pill and 0 renders as a square bar.
        let cornerRadius: CGFloat
    }

    /// The menu bar row, the display's notch areas and the strip's anchor,
    /// resolved once per frame pass.
    ///
    /// Every per-position rule lives here: the row stretch the strip owns, where
    /// status-item measurement starts, the interval a measured menu title or
    /// status item leaves, and the frame clipped into that interval. Three
    /// per-position switches used to recompute the same bundle on every call.
    ///
    /// - `menuBarRow`: the full top row of the target display.
    /// - `screenFrame`: the display's whole frame, used only by `.custom`, which
    ///   may sit anywhere on screen. Anchored positions ignore it.
    /// - `leftNotchArea` / `rightNotchArea`: `NSScreen.auxiliaryTopLeftArea` and
    ///   `auxiliaryTopRightArea`, empty or nil on a display without a notch.
    /// - `margin`: gap between the strip and the notch edge, in points.
    struct MenuBarGeometry {
        let menuBarRow: CGRect
        let screenFrame: CGRect?
        let leftNotchArea: CGRect?
        let rightNotchArea: CGRect?
        let position: GlyphStripPosition
        let margin: CGFloat

        /// The display has a camera housing.
        let notched: Bool
        /// The gap between the two notch areas, or the whole row without a notch.
        let notchGap: CGRect
        /// Where the strip may sit at all: the whole display for `.custom`, else
        /// the menu bar row.
        let area: CGRect
        /// The row stretch this position owns before other menu bar UI is
        /// measured.
        let anchorSpan: ClosedRange<CGFloat>
        /// Widest the strip may be on its own. Anchored positions stop at the
        /// notch or the row's far edge.
        let ownWidth: CGFloat
        /// Furthest x the minimum-width floor may reach: into the notch for a
        /// left strip, past the row end for a right one, past the gap for
        /// `.center`.
        let floorCap: CGFloat
        /// Whether a measured menu-title edge moves this position's near edge. A
        /// notched right strip already starts past the notch, so the menus on the
        /// far side of the gap cannot move it.
        let menuStopApplies: Bool

        init(
            menuBarRow: CGRect,
            screenFrame: CGRect? = nil,
            leftNotchArea: CGRect?,
            rightNotchArea: CGRect?,
            position: GlyphStripPosition,
            margin: CGFloat
        ) {
            self.menuBarRow = menuBarRow
            self.screenFrame = screenFrame
            self.leftNotchArea = leftNotchArea
            self.rightNotchArea = rightNotchArea
            self.position = position
            self.margin = margin
            let notched = GlyphStrip.hasNotch(leftNotchArea: leftNotchArea, rightNotchArea: rightNotchArea)
            self.notched = notched
            let gap = GlyphStrip.notchArea(left: leftNotchArea, right: rightNotchArea, menuBarRow: menuBarRow)
            self.notchGap = gap
            let area = position == .custom ? (screenFrame ?? menuBarRow) : menuBarRow
            self.area = area
            switch position {
            case .custom:
                anchorSpan = area.minX...area.maxX
                ownWidth = area.width
                floorCap = area.maxX
                menuStopApplies = false
            case .leftOfNotch:
                // Hugging the notch leaves the menus as the only left limit; with
                // no notch the strip starts at the row's left edge instead.
                if let left = leftNotchArea, !left.isEmpty {
                    anchorSpan = left.minX...max(left.maxX - margin, left.minX)
                    ownWidth = max(left.maxX - margin - menuBarRow.minX, 0)
                } else {
                    anchorSpan = (menuBarRow.minX + margin)...menuBarRow.maxX
                    ownWidth = menuBarRow.width
                }
                floorCap = anchorSpan.upperBound
                menuStopApplies = true
            case .rightOfNotch:
                if let right = rightNotchArea, !right.isEmpty {
                    anchorSpan = min(right.minX + margin, menuBarRow.maxX)...menuBarRow.maxX
                    ownWidth = max(menuBarRow.maxX - right.minX - margin, 0)
                    floorCap = menuBarRow.maxX
                } else {
                    anchorSpan = menuBarRow.minX...max(menuBarRow.maxX - margin, menuBarRow.minX)
                    ownWidth = menuBarRow.width
                    // The margin cap is the span's far edge, so the floor stops
                    // there too and can never paint past it.
                    floorCap = anchorSpan.upperBound
                }
                menuStopApplies = !notched
            case .center:
                anchorSpan = gap.minX...gap.maxX
                ownWidth = gap.width
                floorCap = gap.maxX
                menuStopApplies = true
            }
        }

        /// Where status-item measurement starts looking. Only windows past this
        /// x can obstruct the strip: for `.center` inside the notch gap that is
        /// the gap's left edge, so overlays and items on the menus' side of the
        /// bar never count against it.
        func searchStartX(menuEndX: CGFloat?) -> CGFloat {
            let menusStart = menuEndX.map { $0 + GlyphStrip.obstructionGap }
            switch position {
            case .leftOfNotch:
                return menusStart ?? menuBarRow.minX
            case .rightOfNotch:
                if let right = rightNotchArea, !right.isEmpty { return right.minX }
                return menusStart ?? menuBarRow.minX
            case .center:
                if notched, let left = leftNotchArea { return left.maxX }
                return menusStart ?? menuBarRow.minX
            case .custom:
                return menuBarRow.minX
            }
        }

        /// Stretch of row left to this position once the front app's menu titles
        /// and other apps' status items are excluded. Nil for free placement, and
        /// when nothing was measured, so the strip keeps its own width instead of
        /// guessing.
        func allowedInterval(menuEndX: CGFloat?, statusItemsX: CGFloat?) -> ClosedRange<CGFloat>? {
            guard position != .custom, menuEndX != nil || statusItemsX != nil else { return nil }
            let menusStop = menuEndX.map { $0 + GlyphStrip.obstructionGap }
            let itemsStop = statusItemsX.map { $0 - GlyphStrip.obstructionGap }
            let low = menuStopApplies
                ? max(anchorSpan.lowerBound, menusStop ?? anchorSpan.lowerBound)
                : anchorSpan.lowerBound
            let high = min(anchorSpan.upperBound, itemsStop ?? anchorSpan.upperBound)
            // A measurement that leaves less room than `minimumVisibleWidth` (a
            // status item tucked right at the anchor edge) still shows a partial
            // first segment instead of hiding every space. Painting over up to
            // that much of a neighbour is the deliberate trade; the floor never
            // reaches past `floorCap`, which is into the notch for a left strip.
            let flooredHigh = max(high, min(low + GlyphStrip.minimumVisibleWidth, floorCap))
            return low...max(low, flooredHigh)
        }

        /// Panel rect for `contentSize` inside this geometry.
        ///
        /// Anchored positions centre vertically in the menu bar row. `.custom`
        /// clamps to the whole display instead, so a dragged strip can reach any
        /// row; `xFraction` and `yFraction` are its place in the spare space, the
        /// same fractions `HUDPosition.custom` stores for the HUD.
        ///
        /// Overflow: content wider than what it may occupy shrinks to that width.
        /// Clamping x alone would hang the excess off the right edge.
        ///
        /// `allowed` is the interval from `allowedInterval`. The strip clips into
        /// it, keeping its anchored edge and cutting the far end, so a long strip
        /// shows its first spaces instead of covering the menus.
        func frame(
            contentSize: CGSize,
            xFraction: Double = 0.5,
            yFraction: Double = 0.5,
            allowed: ClosedRange<CGFloat>? = nil
        ) -> CGRect {
            let height = position == .custom
                ? min(contentSize.height, area.height)
                : min(contentSize.height, menuBarRow.height)
            var width = min(max(contentSize.width, 0), min(area.width, ownWidth))
            if let allowed {
                width = min(width, max(allowed.upperBound - allowed.lowerBound, 0))
            }
            // A too-long anchored strip clips at its own side of the notch
            // instead of sliding under the camera housing, where glyphs would
            // paint into the cutout and vanish.
            let anchoredX: CGFloat
            switch position {
            case .leftOfNotch:
                if let left = leftNotchArea, !left.isEmpty {
                    // `leftNotchArea` is the unobscured strip to the LEFT of the
                    // notch, so its maxX is the notch's left edge. The strip
                    // belongs to that side: its right edge goes there, otherwise
                    // it renders inside the camera housing.
                    anchoredX = left.maxX - margin - width
                } else {
                    anchoredX = menuBarRow.minX + margin
                }
            case .rightOfNotch:
                if let right = rightNotchArea, !right.isEmpty {
                    anchoredX = right.minX + margin
                } else {
                    anchoredX = menuBarRow.maxX - margin - width
                }
            case .center:
                anchoredX = notchGap.midX - width / 2
            case .custom:
                anchoredX = area.minX + max(area.width - width, 0) * CGFloat(xFraction)
            }
            // Never let the strip hang off the side of its area, nor into other
            // menu bar UI.
            var x = min(max(anchoredX, area.minX), max(area.minX, area.maxX - width))
            if let allowed {
                x = min(max(x, allowed.lowerBound), max(allowed.lowerBound, allowed.upperBound - width))
            }
            let y: CGFloat
            if position == .custom {
                let spare = max(area.height - height, 0)
                let desired = area.minY + spare * CGFloat(yFraction)
                y = min(max(desired, area.minY), max(area.minY, area.maxY - height))
            } else {
                // Vertical centring inside the row.
                y = menuBarRow.minY + (menuBarRow.height - height) / 2
            }
            return CGRect(x: x, y: y, width: width, height: height)
        }
    }

    /// True when the panel must sit above the menu bar window. Anchored
    /// placements live in the row; a custom strip dragged into the row must
    /// also outrank the menu bar or clicks never reach it.
    static func usesMenuBarLevel(
        position: GlyphStripPosition,
        frame: CGRect,
        menuBarRow: CGRect
    ) -> Bool {
        position != .custom || frame.intersects(menuBarRow)
    }

    /// One step above `.statusBar`, where other apps' status item windows sit.
    static let overMenuBarLevel = NSWindow.Level(
        rawValue: NSWindow.Level.statusBar.rawValue + 1
    )

    /// Vertical placement rects, laid out top-down inside `bounds` from the
    /// height of each segment. The first height owns the top slot, so a
    /// vertical strip reads in space order from the top edge.
    static func verticalSlots(heights: [CGFloat], in bounds: CGRect) -> [CGRect] {
        var top = bounds.maxY
        return heights.map { height in
            let slot = CGRect(x: bounds.minX, y: top - height, width: bounds.width, height: height)
            top -= height
            return slot
        }
    }

    /// Column count needed when a vertical strip is taller than `available`.
    static func verticalColumnCount(totalHeight: CGFloat, available: CGFloat) -> Int {
        guard totalHeight > available, available > 0 else { return 1 }
        return Int(ceil(totalHeight / available))
    }

    /// Slots for a vertical strip that may wrap into several columns. Each
    /// column fills top-down; a segment that would pass the bottom starts the
    /// next column, so the strip grows sideways instead of off screen.
    static func verticalColumnSlots(
        heights: [CGFloat],
        in bounds: CGRect,
        available: CGFloat,
        columnGap: CGFloat
    ) -> [CGRect] {
        guard !heights.isEmpty, available > 0 else { return [] }
        let columns = verticalColumnCount(totalHeight: heights.reduce(0, +), available: available)
        let width = max((bounds.width - columnGap * CGFloat(columns - 1)) / CGFloat(columns), 1)
        var column = 0
        var top = bounds.maxY
        var slots: [CGRect] = []
        for height in heights {
            if top - height < bounds.minY - 0.5, column + 1 < columns {
                column += 1
                top = bounds.maxY
            }
            let x = bounds.minX + CGFloat(column) * (width + columnGap)
            slots.append(CGRect(x: x, y: top - height, width: width, height: height))
            top -= height
        }
        return slots
    }

    /// One rect per stacked line, filled from the top of `slot` downward.
    /// `indexGap` separates the number line from the first icon line;
    /// `iconGap` separates icon lines from each other.
    static func stackedLines(
        count: Int,
        lineHeight: CGFloat,
        indexGap: CGFloat,
        iconGap: CGFloat,
        in slot: CGRect
    ) -> [CGRect] {
        guard count > 0, lineHeight > 0 else { return [] }
        var top = slot.maxY
        return (0..<count).map { index in
            if index > 0 {
                top -= index == 1 ? indexGap : iconGap
            }
            let rect = CGRect(x: slot.minX, y: top - lineHeight, width: slot.width, height: lineHeight)
            top = rect.minY
            return rect
        }
    }

    /// The `.custom` fractions that reproduce `frame` inside `area` — the
    /// inverse of `frame(...)` for the geometry it was given. `area` is the
    /// menu bar row for anchored placements and the whole screen for `.custom`.
    /// Used to turn a dragged panel frame back into config keys.
    ///
    /// Nil when the strip fills the area on an axis (no spare travel), matching
    /// `HUDDisplay.normalizedPosition`: the caller keeps its stored fractions
    /// instead of dividing by zero.
    static func customFractions(for frame: CGRect, area: CGRect) -> (x: Double, y: Double)? {
        let rangeX = area.width - frame.width
        let rangeY = area.height - frame.height
        guard rangeX > 0, rangeY > 0 else { return nil }
        return (
            Double((frame.minX - area.minX) / rangeX),
            Double((frame.minY - area.minY) / rangeY)
        )
    }

    /// Pointer travel, in screen points, that separates a click from a drag.
    static let dragThreshold: CGFloat = 4

    /// True once the pointer has moved `threshold` points from the press — the
    /// strip should follow the pointer instead of firing the press's click.
    static func exceedsDragThreshold(_ delta: CGVector, threshold: CGFloat = dragThreshold) -> Bool {
        max(abs(delta.dx), abs(delta.dy)) >= threshold
    }

    /// A drag only performs a drop when it reaches another space. Ending on the
    /// pressed space or outside every target is a click, so a slight pointer
    /// wobble cannot eat the click.
    static func dragResolvesToDrop(hudTarget: Int?, targetSpace: Int?, sourceSpace: Int?) -> Bool {
        if hudTarget != nil { return true }
        guard let targetSpace, let sourceSpace else { return false }
        return targetSpace != sourceSpace
    }

    /// Gap kept between the strip and another app's menu bar UI.
    static let obstructionGap: CGFloat = 4

    /// Narrowest stretch the strip will clip into. A measurement that leaves
    /// less room than this (an item tucked right at the anchor edge) still
    /// shows a partial first segment instead of hiding every space.
    static let minimumVisibleWidth: CGFloat = 24

    /// True when the display has a camera housing: AppKit reports both
    /// unobscured top strips as non-empty rects.
    static func hasNotch(leftNotchArea: CGRect?, rightNotchArea: CGRect?) -> Bool {
        guard let left = leftNotchArea, !left.isEmpty,
              let right = rightNotchArea, !right.isEmpty else {
            return false
        }
        return true
    }

    /// The gap between the two notch areas, or the whole row when the display
    /// has no notch.
    static func notchArea(left: CGRect?, right: CGRect?, menuBarRow: CGRect) -> CGRect {
        guard let left, !left.isEmpty, let right, !right.isEmpty else { return menuBarRow }
        return CGRect(
            x: left.maxX,
            y: menuBarRow.minY,
            width: max(right.minX - left.maxX, 0),
            height: menuBarRow.height
        )
    }
}
