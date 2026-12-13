import AppKit
import ApplicationServices
import CoreText

extension GlyphStripStatusView {
    // MARK: - Accessibility

    /// Group element like the panel's glyphs view: it carries the
    /// accessibility notifications (layout/value changes post here) and
    /// VoiceOver descends to the per-segment children. The drawing layer
    /// below has `hitTest` nil, so it never becomes an element itself.
    override func isAccessibilityElement() -> Bool { true }

    /// One VoiceOver child per painted segment, rebuilt on every query from
    /// the live controller state, so a reflow or space change cannot leave
    /// stale labels or frames behind. Pressing a child runs the same left
    /// click command as the mouse path (`GlyphStripAccessibilityElement`)
    /// and never the drag path.
    override func accessibilityChildren() -> [Any]? {
        guard let controller else { return nil }
        accessibilitySegments = controller.segments.indices.compactMap { index in
            let segment = controller.segments[index]
            let options = controller.renderOptions
            // A name reaches VoiceOver only when the strip paints it, and only
            // when it survives the same trim/blank rule, so numbers mode keeps
            // today's labels exactly. Same expression as the floating panel.
            let spaceName = segment.spaceIndex.flatMap {
                GlyphStrip.spaceName(for: $0, options: options)
            }
            let label = GlyphStrip.accessibilityLabel(
                for: segment,
                focused: segment.spaceIndex != nil && segment.spaceIndex == controller.focusedSpaceIndex,
                spaceName: spaceName
            )
            guard !label.isEmpty else { return nil }
            let element = GlyphStripAccessibilityElement()
            element.controller = controller
            let kind = GlyphStripAccessibilityElement.Kind(segment: segment)
            element.kind = kind
            element.setAccessibilityParent(self)
            element.setAccessibilityRole(kind.isButton ? .button : .staticText)
            element.setAccessibilityLabel(label)
            if let rect = segmentLayout.slot(index) {
                let windowRect = convert(rect, to: nil)
                element.setAccessibilityFrame(window?.convertToScreen(windowRect) ?? rect)
            }
            return element
        }
        return accessibilitySegments
    }
}