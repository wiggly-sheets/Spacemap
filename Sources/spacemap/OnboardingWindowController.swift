import AppKit
import SwiftUI

/// One onboarding window per launch; closing it leaves the config untouched.
@MainActor
final class OnboardingWindowController {
    static let shared = OnboardingWindowController()

    private var window: NSWindow?
    private var hosting: NSHostingController<AnyView>?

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
        window.title = "Welcome to Spacemap"
        window.styleMask = [.titled, .closable]
        window.isReleasedWhenClosed = false
        window.center()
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
