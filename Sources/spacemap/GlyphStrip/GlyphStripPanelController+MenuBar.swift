import AppKit
import CoreGraphics

extension GlyphStripPanelController {
    // MARK: - Menu bar furniture

    /// Stretch of row left free by the front app's menus and by other apps'
    /// status items. Nil for free placement, on a display without the menu bar,
    /// and when nothing could be measured.
    func menuBarObstructions(
        geometry: GlyphStrip.MenuBarGeometry,
        screen: NSScreen?
    ) -> ClosedRange<CGFloat>? {
        guard measuresMenuBarObstructions,
              !config.glyphStrip.drawOverMenuBarItems,
              geometry.position != .custom
        else { return nil }
        let measurement = obstructionCache.measurement(
            geometry: geometry,
            screenFrame: ScreenContext.screenFrame(on: screen),
            barHeight: geometry.menuBarRow.height
        )
        return geometry.allowedInterval(
            menuEndX: measurement.menuEndX,
            statusItemsX: measurement.statusItemsX
        )
    }

    /// Front-app switches change the menu titles the strip clips against, so the
    /// next measurement must not reuse the previous app's cache. The frame is
    /// re-applied here, so the clip heals on this pass instead of waiting for the
    /// next poll tick.
    func invalidateMenuBarObstructions() {
        obstructionCache.clear()
        if panel?.isVisible == true {
            applyFrame()
        }
    }

    /// Obstruction measurements only refresh on frame passes, so a stale clip (a
    /// status item that appeared or vanished while idle) would stick until the
    /// next yabai signal. The overlay timer re-applies the frame once the cache is
    /// over a second old; the measurement itself stays cached.
    func reapplyFrameIfObstructionsStale() {
        // Free placement never measures obstructions, so there is nothing to
        // refresh: excluding it here keeps the idle timer from re-applying its
        // frame on every tick.
        guard panel?.isVisible == true,
              resolvedPlacement.position != .custom,
              !drawsOverMenuBarItems,
              measuresMenuBarObstructions,
              obstructionCache.isStale()
        else { return }
        applyFrame()
    }

    // MARK: - Bar sample

    /// Bar pixels under the strip, kept by the sampler. The drawing layer paints
    /// them behind the glyphs.
    var sampledBackdrop: CGImage? { backdropSampler.image }

    /// Bar pixels under the strip, captured while it draws over items with no
    /// backdrop of its own. Painting them hides the covered items and keeps the
    /// strip reading as part of the bar.
    func refreshBackdropSample(force: Bool = false) {
        let surface = backgroundSurface
        let hadSample = backdropSampler.image != nil
        var captured = false
        if surface.samplesBarPixels, let panel, panel.isVisible, panel.windowNumber > 0 {
            if GlyphStripBackdropSample.isPermitted {
                let rect = GlyphStripBackdropSample.quartzRect(
                    appKitFrame: panel.frame,
                    quartzTop: ScreenContext.mainScreenFrame().maxY
                )
                // A drag applies a frame per mouse event; the bar under an
                // unchanged frame cannot have changed either.
                captured = backdropSampler.refresh(
                    rect: rect,
                    belowWindow: panel.windowNumber,
                    force: force
                )
            } else {
                GlyphStripBackdropSample.requestPermission()
                backdropSampler.clear()
            }
        } else {
            backdropSampler.clear()
        }
        // The sample decides the surface: a captured bar paints itself, while the
        // promoted `.solid` fallback is a real fill that needs a shadow.
        updatePanelShadow()
        // A clear that dropped a sample (permission lost, or the surface
        // stopped sampling) must repaint: the captured pixels stay on screen
        // until something else dirties the view, while the shadow above has
        // already switched. Nothing captured and nothing dropped stays cheap.
        guard captured || (hadSample && backdropSampler.image == nil) else { return }
        // The overlay timer's forced captures land here with no frame pass
        // behind them, so paint the fresh sample instead of the stale one.
        glyphs?.needsDisplay = true
    }

    /// Shadow follows the surface actually painted. A `.none` strip draws only
    /// glyph ink, and the window server would cast their outline as a black
    /// shadow; any painted surface casts its own.
    func updatePanelShadow() {
        guard let panel else { return }
        let castsShadow = backgroundSurface.castsShadow
        if panel.hasShadow != castsShadow {
            panel.hasShadow = castsShadow
        }
    }
}