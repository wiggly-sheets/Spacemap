import AppKit

/// One space's screenshot, floating next to the strip.
///
/// Lives in its own borderless panel so it never steals focus and never
/// resizes the strip. Dismisses itself so a preview cannot outlive its
/// usefulness.
extension GlyphStripPanelController {
    func showSpacePreview(_ index: Int) {
        // Wheel events after a dismiss would open the card straight back up.
        if previewDismissedSpace == index,
           let dismissed = previewDismissedAt,
           Date().timeIntervalSince(dismissed) < 0.4 {
            return
        }
        // One gesture emits a burst of wheel events: keep the card open for
        // them, but a later scroll on the same space means "hide".
        if spacePreviewWindow != nil, previewSpaceIndex == index {
            if let shown = previewShownAt, Date().timeIntervalSince(shown) < 0.35 {
                schedulePreviewDismiss()
            } else {
                hideSpacePreview()
            }
            return
        }
        hideSpacePreview()
        guard let screen = panel?.screen ?? NSScreen.main,
              let strip = panel?.frame else { return }
        previewSpaceIndex = index
        previewShownAt = Date()

        let image = previewCache[index] ?? MainActor.assumeIsolated {
            ThumbnailStore.shared.image(forSpace: index)
        }
        let maxWidth = min(480, screen.visibleFrame.width * 0.5)
        let maxHeight = min(320, screen.visibleFrame.height * 0.5)
        let size = previewSize(forSpace: index, maxWidth: maxWidth, maxHeight: maxHeight)

        let window = NSPanel(
            contentRect: NSRect(origin: .zero, size: size),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        window.isOpaque = false
        window.backgroundColor = .clear
        window.hasShadow = true
        window.level = .floating
        window.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle]
        window.ignoresMouseEvents = true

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

        window.contentView = content
        window.setFrameOrigin(previewOrigin(size: size, strip: strip, screen: screen))
        window.orderFrontRegardless()
        spacePreviewWindow = window
        // A recent capture is shown at once and refreshed in the background.
        let fresh = previewCacheDate[index].map { Date().timeIntervalSince($0) < 1 } ?? false
        if !fresh {
            requestPreviewImage(index: index, window: window, imageView: imageView, label: label)
        }
        schedulePreviewDismiss()
        if let image { cachePreview(image, for: index) }
    }

    /// Full-resolution previews are large, so keep the two most recent ones.
    private func cachePreview(_ image: NSImage, for index: Int) {
        previewCache[index] = image
        previewCacheDate[index] = Date()
        while previewCache.count > 2,
              let oldest = previewCacheDate.min(by: { $0.value < $1.value })?.key {
            previewCache[oldest] = nil
            previewCacheDate[oldest] = nil
        }
    }

    /// Stale screenshots are better than none, but a timed clear keeps the
    /// desktop free when the pointer moves on.
    private func schedulePreviewDismiss() {
        spacePreviewTimer?.invalidate()
        spacePreviewTimer = Timer.scheduledTimer(withTimeInterval: 3, repeats: false) { [weak self] _ in
            Task { @MainActor in self?.hideSpacePreview() }
        }
    }

    func hideSpacePreview() {
        spacePreviewTimer?.invalidate()
        spacePreviewTimer = nil
        spacePreviewPollTimer?.invalidate()
        spacePreviewPollTimer = nil
        spacePreviewWindow?.orderOut(nil)
        spacePreviewWindow = nil
        if let closed = previewSpaceIndex {
            previewDismissedSpace = closed
            previewDismissedAt = Date()
        }
        previewSpaceIndex = nil
        previewShownAt = nil
        // Full-resolution bitmaps are tens of megabytes each; a closed preview
        // must not keep them.
        previewCache.removeAll()
        previewCacheDate.removeAll()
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
        guard #available(macOS 14.0, *), let state = coordinator.state else { return }
        let requests = ThumbnailRequestBuilder.captureRequests(
            for: state,
            spaceIndices: [index],
            thumbnailPixelSize: ThumbnailRequestBuilder.nativePixelSize(
                for: state.displayBounds(forSpace: index)
            ),
            includeWallpaper: config.showThumbnailWallpaper
        )
        guard !requests.isEmpty else { return }
        ThumbnailCache.shared.refreshSpaces(requests, force: true)
        spacePreviewPollTimer?.invalidate()
        spacePreviewPollTimer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) {
            [weak self, weak window, weak imageView, weak label] _ in
            Task { @MainActor in
                guard let self, let window, self.spacePreviewWindow === window,
                      let fresh = ThumbnailStore.shared.image(forSpace: index) else { return }
                imageView?.image = fresh
                label?.isHidden = true
                self.cachePreview(fresh, for: index)
                self.spacePreviewPollTimer?.invalidate()
                self.spacePreviewPollTimer = nil
            }
        }
    }

    /// Sized from the display's shape, not the image, so the card keeps its
    /// size while the capture loads and does not shrink when one is reused.
    private func previewSize(forSpace index: Int, maxWidth: CGFloat, maxHeight: CGFloat) -> CGSize {
        let frame = coordinator.state?.displayBounds(forSpace: index) ?? .zero
        let aspect = frame.width > 0 && frame.height > 0 ? frame.width / frame.height : 1.6
        let multiplier = config.glyphStrip.previewScale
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
