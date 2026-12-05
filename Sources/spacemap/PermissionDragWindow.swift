import AppKit

/// Which privacy pane a drag helper points at.
enum PermissionDragKind {
    case accessibility
    case screenRecording

    var title: String { "Drag Spacemap" }

    var instruction: String {
        switch self {
        case .accessibility: return "Drag into Accessibility"
        case .screenRecording: return "Drag into Screen Recording"
        }
    }

    var settingsURL: URL? {
        let path: String
        switch self {
        case .accessibility: path = "Privacy_Accessibility"
        case .screenRecording: path = "Privacy_ScreenCapture"
        }
        return URL(string: "x-apple.systempreferences:com.apple.preference.security?\(path)")
    }
}

final class PermissionDragWindowController: NSWindowController {
    static let shared = PermissionDragWindowController()

    private static let cardSize = NSSize(width: 200, height: 210)
    private let draggable = DraggableAppIconView(frame: NSRect(origin: .zero, size: cardSize))

    private init() {
        let panel = NSPanel(
            contentRect: NSRect(origin: .zero, size: Self.cardSize),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.level = .floating
        panel.hidesOnDeactivate = false
        panel.isReleasedWhenClosed = false
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        super.init(window: panel)

        let container = NSView(frame: NSRect(origin: .zero, size: Self.cardSize))
        let glass = Self.makeGlass()
        glass.frame = container.bounds
        glass.autoresizingMask = [.width, .height]
        container.addSubview(glass)

        draggable.frame = container.bounds
        draggable.autoresizingMask = [.width, .height]
        container.addSubview(draggable)

        let close = NSButton(
            image: NSImage(systemSymbolName: "xmark.circle.fill", accessibilityDescription: "Close")
                ?? NSImage(),
            target: self,
            action: #selector(closeCard)
        )
        close.isBordered = false
        close.contentTintColor = .secondaryLabelColor
        close.frame = NSRect(x: Self.cardSize.width - 30, y: Self.cardSize.height - 32, width: 22, height: 22)
        close.autoresizingMask = [.minXMargin, .minYMargin]
        container.addSubview(close)

        panel.contentView = container
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func show(_ kind: PermissionDragKind = .accessibility) {
        draggable.permission = kind
        if let url = kind.settingsURL { NSWorkspace.shared.open(url) }
        guard let window else { return }
        window.center()
        NSApp.activate(ignoringOtherApps: true)
        window.orderFrontRegardless()
        // The settings app takes focus a moment later; front the card again.
        DispatchQueue.main.async { [weak window] in
            NSApp.activate(ignoringOtherApps: true)
            window?.orderFrontRegardless()
        }
    }

    @objc private func closeCard() {
        window?.orderOut(nil)
    }

    private static func makeGlass() -> NSView {
        if #available(macOS 26.0, *) {
            let glass = PassThroughGlassView()
            glass.style = .regular
            glass.cornerRadius = 22
            return glass
        }
        let glass = NSVisualEffectView()
        glass.material = .hudWindow
        glass.blendingMode = .behindWindow
        glass.state = .active
        glass.wantsLayer = true
        glass.layer?.cornerRadius = 22
        glass.layer?.masksToBounds = true
        return glass
    }
}

@available(macOS 26.0, *)
private final class PassThroughGlassView: NSGlassEffectView {
    override func hitTest(_ point: NSPoint) -> NSView? { nil }
}

private final class DraggableAppIconView: NSView, NSDraggingSource {
    var permission: PermissionDragKind = .accessibility {
        didSet { needsDisplay = true }
    }

    override var isFlipped: Bool { false }

    override func draw(_ dirtyRect: NSRect) {
        let icon = NSApp.applicationIconImage ?? NSImage(named: NSImage.applicationIconName)
        let side: CGFloat = 96
        let rect = NSRect(x: (bounds.width - side) / 2, y: 78, width: side, height: side)
        icon?.draw(in: rect)

        let paragraph = NSMutableParagraphStyle()
        paragraph.alignment = .center
        let attributes: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: 12, weight: .semibold),
            .foregroundColor: NSColor.labelColor,
            .paragraphStyle: paragraph
        ]
        let text = permission.instruction as NSString
        text.draw(
            in: NSRect(x: 12, y: 46, width: bounds.width - 24, height: 32),
            withAttributes: attributes
        )

        let hint = "then relaunch Spacemap" as NSString
        (hint as NSString).draw(
            in: NSRect(x: 12, y: 24, width: bounds.width - 24, height: 20),
            withAttributes: [
                .font: NSFont.systemFont(ofSize: 11),
                .foregroundColor: NSColor.secondaryLabelColor,
                .paragraphStyle: paragraph
            ]
        )
    }

    override func mouseDown(with event: NSEvent) {
        let item = NSDraggingItem(pasteboardWriter: Bundle.main.bundleURL as NSURL)
        item.setDraggingFrame(bounds, contents: NSApp.applicationIconImage)
        beginDraggingSession(with: [item], event: event, source: self)
    }

    func draggingSession(
        _ session: NSDraggingSession,
        sourceOperationMaskFor context: NSDraggingContext
    ) -> NSDragOperation {
        .copy
    }

    func draggingSession(
        _ session: NSDraggingSession,
        endedAt screenPoint: NSPoint,
        operation: NSDragOperation
    ) {
        if operation == .copy { window?.orderOut(nil) }
    }
}
