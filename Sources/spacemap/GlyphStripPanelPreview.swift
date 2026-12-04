import AppKit

/// One space's screenshot, floating next to the strip.
///
/// Lives in its own borderless panel so it never steals focus and never
/// resizes the strip. Dismisses itself so a preview cannot outlive its
/// usefulness.
extension GlyphStripPanelController {
    func showSpacePreview(_ index: Int) {
        hideSpacePreview()
        guard let screen = panel?.screen ?? NSScreen.main,
              let strip = panel?.frame else { return }

        let image = MainActor.assumeIsolated {
            ThumbnailStore.shared.image(forSpace: index)
        }
        let maxWidth = min(480, screen.visibleFrame.width * 0.5)
        let maxHeight = min(320, screen.visibleFrame.height * 0.5)
        let size = previewSize(for: image, maxWidth: maxWidth, maxHeight: maxHeight)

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
        content.layer?.backgroundColor = NSColor.black.withAlphaComponent(0.85).cgColor

        if let image {
            let imageView = NSImageView(frame: content.bounds)
            imageView.image = image
            imageView.imageScaling = .scaleAxesIndependently
            imageView.autoresizingMask = [.width, .height]
            content.addSubview(imageView)
        } else {
            let label = NSTextField(labelWithString: "Space \(index)")
            label.font = .systemFont(ofSize: 15, weight: .medium)
            label.textColor = .secondaryLabelColor
            label.alignment = .center
            label.frame = content.bounds
            label.autoresizingMask = [.width, .height]
            content.addSubview(label)
        }

        window.contentView = content
        window.setFrameOrigin(previewOrigin(size: size, strip: strip, screen: screen))
        window.orderFrontRegardless()
        spacePreviewWindow = window

        // Stale screenshots are better than none, but a timed clear keeps the
        // desktop free when the pointer moves on.
        spacePreviewTimer = Timer.scheduledTimer(withTimeInterval: 3, repeats: false) { [weak self] _ in
            Task { @MainActor in self?.hideSpacePreview() }
        }
    }

    func hideSpacePreview() {
        spacePreviewTimer?.invalidate()
        spacePreviewTimer = nil
        spacePreviewWindow?.orderOut(nil)
        spacePreviewWindow = nil
    }

    private func previewSize(for image: NSImage?, maxWidth: CGFloat, maxHeight: CGFloat) -> CGSize {
        guard let image, image.size.width > 0, image.size.height > 0 else {
            return CGSize(width: 240, height: 80)
        }
        let scale = min(maxWidth / image.size.width, maxHeight / image.size.height, 1)
        return CGSize(width: image.size.width * scale, height: image.size.height * scale)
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
