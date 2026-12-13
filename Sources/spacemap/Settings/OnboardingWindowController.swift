import AppKit
import SwiftUI

/// One onboarding window per launch; closing it leaves the config untouched.
@MainActor
final class OnboardingWindowController {
    static let shared = OnboardingWindowController()

    private var window: NSWindow?
    private var hosting: NSHostingController<AnyView>?

    /// Re-runs setup from Settings, saving straight to the config file and
    /// letting the settings observer reload everything else.
    func showFromCurrentConfig() {
        var config = ConfigStore.load()
        show(config: config, onFinish: { hotkey, cols, style, jump in
            if let parsed = Hotkey.parseHotkey(hotkey) { config.hotkey = parsed }
            config.cols = cols
            config.cellStyle = style
            config.jumpToSpaceEnabled = jump
            ConfigStore.saveConfig(config)
            NotificationCenter.default.post(name: .settingsChanged, object: nil)
        }, onLater: {})
    }

    func show(
        config: SpacemapConfig,
        onFinish: @escaping (String, Int, CellStyle, Bool) -> Void,
        onLater: @escaping () -> Void
    ) {
        let root = AnyView(
            OnboardingView(
                config: config,
                onFinish: { [weak self] hotkey, cols, style, jump in
                    self?.close()
                    onFinish(hotkey, cols, style, jump)
                },
                onLater: { [weak self] in
                    self?.close()
                    onLater()
                }
            )
        )
        if let hosting, let window {
            hosting.rootView = root
            window.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
            return
        }
        let hosting = NSHostingController(rootView: root)
        let window = NSWindow(contentViewController: hosting)
        window.title = "Welcome"
        window.styleMask = [.titled, .closable, .fullSizeContentView]
        window.titleVisibility = .hidden
        window.titlebarAppearsTransparent = true
        window.isMovableByWindowBackground = true
        window.isReleasedWhenClosed = false
        window.center()
        // Opens calm like the other windows: nothing focused, Return still
        // triggers the default button.
        window.initialFirstResponder = nil
        self.hosting = hosting
        self.window = window
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    func close() {
        window?.close()
        window = nil
        hosting = nil
    }
}
