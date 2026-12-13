import Cocoa
import SwiftUI

class SettingsWindowController: NSWindowController {
    static let frameAutosaveName = "Spacemap Settings Window"
    private static let sidebarToggleItemID = NSToolbarItem.Identifier("SpacemapSidebarToggle")
    /// Shared with SettingsView's @AppStorage sidebar visibility.
    private static let sidebarVisibleDefaultsKey = "settingsSidebarVisible"

    private weak var sidebarToggleItem: NSToolbarItem?
    private let hostingController: NSHostingController<SettingsView>
    /// Owns the edit session so a closing window can flush it.
    let draft: SettingsDraft

    init(yabaiService: YabaiService, themeStore: ThemeStore, themeCatalog: ThemeCatalogService) {
        let draft = SettingsDraft()
        self.draft = draft
        let hostingController = NSHostingController(
            rootView: SettingsView(
                yabaiService: yabaiService,
                themeStore: themeStore,
                themeCatalog: themeCatalog,
                draft: draft
            )
        )
        self.hostingController = hostingController

        let windowRect = NSRect(x: 0, y: 0, width: 900, height: 820)
        let window = NSWindow(
            contentRect: windowRect,
            styleMask: [.titled, .closable, .resizable, .miniaturizable, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        window.title = "Settings"
        window.titleVisibility = .hidden
        window.titlebarAppearsTransparent = true
        window.toolbarStyle = .unified
        let toolbar = NSToolbar()
        toolbar.showsBaselineSeparator = false
        window.toolbar = toolbar
        window.minSize = NSSize(width: 720, height: 520)
        window.maxSize = NSSize(width: 1400, height: 10000)
        if window.setFrameUsingName(Self.frameAutosaveName) {
            Self.clampWidth(window)
        } else {
            window.center()
        }
        window.setFrameAutosaveName(Self.frameAutosaveName)
        // Settings opens calm: no control starts focused or selected.
        window.initialFirstResponder = nil

        super.init(window: window)
        toolbar.delegate = self
        toolbar.insertItem(withItemIdentifier: Self.sidebarToggleItemID, at: 0)

        // The glass can only sample the desktop when the window itself is
        // transparent. With the default opaque `windowBackgroundColor` the
        // detail column just shows a flat, frosted window background.
        window.isOpaque = false
        window.backgroundColor = .clear

        window.contentView = Self.makeEffectRoot(hostingView: hostingController.view)
        // Draft undo registers on the window's manager so Cmd-Z from the
        // Edit menu reaches it once no text field owns the action.
        draft.undoManager = window.undoManager
    }

    /// An autosaved frame from an older, narrower build would leave the sidebar
    /// truncated, so widen it to the minimum. The origin stays put.
    private static func clampWidth(_ window: NSWindow) {
        guard window.frame.width < window.minSize.width else { return }
        var frame = window.frame
        frame.size.width = window.minSize.width
        window.setFrame(frame, display: false)
    }

    required init?(coder: NSCoder) {
        nil
    }

    @objc private func toggleSidebar(_ sender: Any?) {
        let key = Self.sidebarVisibleDefaultsKey
        let visible = UserDefaults.standard.object(forKey: key) as? Bool ?? true
        UserDefaults.standard.set(!visible, forKey: key)
        refreshSidebarToggleItem()
    }

    /// Toolbar label follows sidebar state, like the View menu title.
    func refreshSidebarToggleItem() {
        guard let item = sidebarToggleItem else { return }
        let visible = UserDefaults.standard.object(forKey: Self.sidebarVisibleDefaultsKey) as? Bool ?? true
        let title = visible ? "Hide Sidebar" : "Show Sidebar"
        item.label = title
        item.toolTip = title
        item.image = NSImage(
            systemSymbolName: "sidebar.left",
            accessibilityDescription: title
        )
    }

    func showWindow() {
        super.showWindow(nil)
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
    }

    /// Write a debounced edit before the window goes away.
    func flushSettings() {
        draft.flush()
    }

    /// A config replacement is about to rebuild this window: drop the edit in
    /// flight instead of writing it over the new file.
    func discardPendingSettingsSave() {
        draft.cancelPendingSave()
    }

    /// Native settings-window backdrop. Uses NSVisualEffectView on every
    /// macOS version: NSGlassEffectView behind editable SwiftUI content can
    /// flash black while typing (Tahoe rendering bug, same as the one Apple's
    /// recommended workaround reverts). Behind-window blending still samples
    /// the desktop through the transparent window.
    private static func makeEffectRoot(hostingView: NSView) -> NSView {
        let root = NSVisualEffectView()
        root.material = .underWindowBackground
        root.blendingMode = .behindWindow
        root.state = .active
        pinContent(hostingView, in: root)
        return root
    }

    /// The effect root fills the whole window and the SwiftUI content fills the
    /// root, so the sidebar runs up under the traffic lights like System
    /// Settings. SwiftUI keeps the sidebar rows inside the titlebar safe area.
    private static func pinContent(_ view: NSView, in root: NSView) {
        view.wantsLayer = true
        view.layer?.backgroundColor = NSColor.clear.cgColor
        view.translatesAutoresizingMaskIntoConstraints = false
        root.addSubview(view)
        NSLayoutConstraint.activate([
            view.leadingAnchor.constraint(equalTo: root.leadingAnchor),
            view.trailingAnchor.constraint(equalTo: root.trailingAnchor),
            view.topAnchor.constraint(equalTo: root.topAnchor),
            view.bottomAnchor.constraint(equalTo: root.bottomAnchor),
        ])
    }
}

extension SettingsWindowController: NSToolbarDelegate {
    func toolbar(
        _ toolbar: NSToolbar,
        itemForItemIdentifier itemIdentifier: NSToolbarItem.Identifier,
        willBeSent flag: Bool
    ) -> NSToolbarItem? {
        guard itemIdentifier == Self.sidebarToggleItemID else { return nil }
        let item = NSToolbarItem(itemIdentifier: itemIdentifier)
        item.target = self
        item.action = #selector(toggleSidebar(_:))
        sidebarToggleItem = item
        refreshSidebarToggleItem()
        return item
    }
}
