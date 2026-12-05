import AppKit

/// One space's screenshot, floating next to the strip.
///
/// Owns its panel, timers and reopen policy, so the strip controller only
/// forwards a space index instead of carrying ten preview fields.
final class SpacePreviewController {
    private weak var owner: GlyphStripPanelController?
    private var window: NSPanel?
    private var dismissTimer: Timer?
    private var pollTimer: Timer?
    private var spaceIndex: Int?
    private var shownAt: Date?
    private var dismissedAt: Date?
    private var dismissedSpace: Int?

    init(owner: GlyphStripPanelController) {
        self.owner = owner
    }

    func show(_ index: Int) {
        // Wheel events after a dismiss would open the card straight back up.
        if dismissedSpace == index,
           let dismissed = dismissedAt,
           Date().timeIntervalSince(dismissed) < 0.4 {
            return
        }
        // One gesture emits a burst of wheel events: keep the card open for
        // them, but a later scroll on the same space means "hide".
        if window != nil, spaceIndex == index {
            if let shown = shownAt, Date().timeIntervalSince(shown) < 0.35 {
                scheduleDismiss()
            } else {
                hide()
            }
            return
        }
        hide()
        guard let owner,
              let screen = owner.panel?.screen ?? NSScreen.main,
              let strip = owner.panel?.frame else { return }
        spaceIndex = index
        shownAt = Date()

        let image = MainActor.assumeIsolated {
            ThumbnailStore.shared.image(forSpace: index)
        }
        let maxWidth = min(480, screen.visibleFrame.width * 0.5)
        let maxHeight = min(320, screen.visibleFrame.height * 0.5)
        let size = previewSize(forSpace: index, maxWidth: maxWidth, maxHeight: maxHeight)

        let panel = NSPanel(
            contentRect: NSRect(origin: .zero, size: size),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.level = .floating
        panel.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle]
        panel.ignoresMouseEvents = true

        let content = NSView(frame: NSRect(origin: .zero, size: size))
        content.wantsLayer = true
        content.layer?.cornerRadius = 12
        content.layer?.masksToBounds = true
        content.layer?.borderWidth = 1
        content.layer?.borderColor = NSColor.white.withAlphaComponent(0.15).cgColor
        // Lighter while the capture is in flight so the wait reads as loading
        // rather than a black box.
        content.layer?.backgroundColor = NSColor.black.withAlphaComponent(image == nil ? 0.5 : 0.85).cgColor

        let imageView = NSImageView(frame: content.bounds)
        imageView.image = image
        imageView.imageScaling = .scaleAxesIndependently
        imageView.autoresizingMask = [.width, .height]
        content.addSubview(imageView)

        let label = NSTextField(labelWithString: "Space \(index)")
        label.font = .systemFont(ofSize: 15, weight: .medium)
        label.textColor = .secondaryLabelColor
        label.alignment = .center
        label.frame = content.bounds
        label.autoresizingMask = [.width, .height]
        label.isHidden = image != nil
        content.addSubview(label)

        panel.contentView = content
        panel.setFrameOrigin(previewOrigin(size: size, strip: strip, screen: screen))
        panel.orderFrontRegardless()
        window = panel
        requestPreviewImage(index: index, window: panel, imageView: imageView, label: label)
        scheduleDismiss()
    }

    func hide() {
        dismissTimer?.invalidate()
        dismissTimer = nil
        pollTimer?.invalidate()
        pollTimer = nil
        window?.orderOut(nil)
        window = nil
        if let closed = spaceIndex {
            dismissedSpace = closed
            dismissedAt = Date()
        }
        spaceIndex = nil
        shownAt = nil
    }

    private func scheduleDismiss() {
        dismissTimer?.invalidate()
        dismissTimer = Timer.scheduledTimer(withTimeInterval: 3, repeats: false) { [weak self] _ in
            Task { @MainActor in self?.hide() }
        }
    }

    /// Captures this space on demand: the store is only filled while the HUD
    /// draws thumbnail cells, so a preview from the strip usually starts empty.
    private func requestPreviewImage(
        index: Int,
        window: NSPanel,
        imageView: NSImageView,
        label: NSTextField
    ) {
        // Only the first preview asks: a card on every scroll would nag.
        guard SystemPermissions.hasScreenRecording else {
            SystemPermissions.requestScreenRecordingOrOpenSettings()
            return
        }
        guard let owner,
              #available(macOS 14.0, *),
              let state = owner.coordinator.state else { return }
        let requests = ThumbnailRequestBuilder.captureRequests(
            for: state,
            spaceIndices: [index],
            thumbnailPixelSize: ThumbnailRequestBuilder.nativePixelSize(
                for: state.displayBounds(forSpace: index)
            ),
            includeWallpaper: owner.config.showThumbnailWallpaper
        )
        guard !requests.isEmpty else { return }
        ThumbnailCache.shared.refreshSpaces(requests, force: true)
        pollTimer?.invalidate()
        pollTimer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) {
            [weak self, weak window, weak imageView, weak label] _ in
            Task { @MainActor in
                guard let self, let window, self.window === window,
                      let fresh = ThumbnailStore.shared.image(forSpace: index) else { return }
                imageView?.image = fresh
                label?.isHidden = true
                self.pollTimer?.invalidate()
                self.pollTimer = nil
            }
        }
    }

    /// Sized from the display's shape, not the image, so the card keeps its
    /// size while the capture loads and does not shrink when one is reused.
    private func previewSize(forSpace index: Int, maxWidth: CGFloat, maxHeight: CGFloat) -> CGSize {
        let frame = owner?.coordinator.state?.displayBounds(forSpace: index) ?? .zero
        let aspect = frame.width > 0 && frame.height > 0 ? frame.width / frame.height : 1.6
        let multiplier = owner?.config.glyphStrip.previewScale ?? 1
        var width = min(maxWidth, 480 * multiplier)
        var height = width / aspect
        let tallLimit = min(maxHeight, 320 * multiplier)
        if height > tallLimit {
            height = tallLimit
            width = height * aspect
        }
        return CGSize(width: width, height: height)
    }

    /// Under the strip on the top half of the screen, over it on the bottom.
    private func previewOrigin(size: CGSize, strip: CGRect, screen: NSScreen) -> CGPoint {
        let gap: CGFloat = 8
        let below = strip.midY > screen.frame.midY
        let y = below ? strip.minY - gap - size.height : strip.maxY + gap
        let x = min(
            max(strip.midX - size.width / 2, screen.visibleFrame.minX),
            screen.visibleFrame.maxX - size.width
        )
        return CGPoint(x: x, y: y)
    }
}

extension GlyphStripPanelController {
    func showSpacePreview(_ index: Int) { spacePreview.show(index) }
    func hideSpacePreview() { spacePreview.hide() }
}
