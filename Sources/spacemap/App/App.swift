import AppKit
import ServiceManagement
import Sparkle

final class AppDelegate: NSObject, NSApplicationDelegate, SPUUpdaterDelegate {


    private let services: SpacemapServices
    private var lifecycleService: ApplicationLifecycleService


    init(services: SpacemapServices = SpacemapServices()) {
        self.services = services
        self.lifecycleService = ApplicationLifecycleService(services: services, hud: services.hud)
        super.init()
    }


    func applicationDidFinishLaunching(_ notification: Notification) {
        installMainMenu()
        lifecycleService.applicationDidFinishLaunching(notification)
    }

    func applicationWillTerminate(_ notification: Notification) {
        lifecycleService.applicationWillTerminate(notification)
    }


    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        services.showSettingsWindow()
        return false
    }

    func application(_ application: NSApplication, open urls: [URL]) {
        services.openDeepLinks(urls)
    }

    @objc func checkForUpdates() {
        services.checkForUpdates()
    }

    @objc func showAboutSpacemap() {
        services.showAboutWindow()
    }

    @objc func showSettings() {
        services.showSettingsWindow()
    }

    /// View > Show/Hide Sidebar, mirroring the Settings toolbar toggle.
    /// The shared UserDefaults key is the one SettingsView observes.
    @objc func toggleSettingsSidebar() {
        let key = "settingsSidebarVisible"
        let visible = UserDefaults.standard.object(forKey: key) as? Bool ?? true
        UserDefaults.standard.set(!visible, forKey: key)
        (NSApp.keyWindow?.windowController as? SettingsWindowController)?.refreshSidebarToggleItem()
    }

    func validateMenuItem(_ item: NSMenuItem) -> Bool {
        guard item.action == #selector(toggleSettingsSidebar) else { return true }
        let visible = UserDefaults.standard.object(forKey: "settingsSidebarVisible") as? Bool ?? true
        item.title = visible ? "Hide Sidebar" : "Show Sidebar"
        return NSApp.keyWindow?.windowController is SettingsWindowController
    }

    @objc func showSpacemapHelp() {
        NSWorkspace.shared.open(URL(string: "https://github.com/wiggly-sheets/Spacemap")!)
    }

    /// LSUIElement apps get no main menu from SwiftUI. Build the standard
    /// App/Edit/Window/Help menu so Settings (Cmd-,), Quit (Cmd-Q), Edit
    /// shortcuts and Window commands work whenever a Spacemap window is key.
    private func installMainMenu() {
        func item(_ title: String, _ action: Selector?, _ key: String,
                  target: AnyObject? = nil, mask: NSEvent.ModifierFlags = .command) -> NSMenuItem {
            let menuItem = NSMenuItem(title: title, action: action, keyEquivalent: key)
            menuItem.target = target
            menuItem.keyEquivalentModifierMask = mask
            return menuItem
        }

        let appMenu = NSMenu()
        appMenu.addItem(item("About Spacemap", #selector(showAboutSpacemap), "", target: self))
        appMenu.addItem(item("Settings…", #selector(showSettings), ",", target: self))
        appMenu.addItem(.separator())
        if let servicesMenu = NSApp.servicesMenu {
            let servicesItem = NSMenuItem(title: "Services", action: nil, keyEquivalent: "")
            servicesItem.submenu = servicesMenu
            appMenu.addItem(servicesItem)
            appMenu.addItem(.separator())
        }
        appMenu.addItem(item("Hide Spacemap", #selector(NSApplication.hide(_:)), "h"))
        appMenu.addItem(item("Hide Others", #selector(NSApplication.hideOtherApplications(_:)), "h", mask: [.command, .option]))
        appMenu.addItem(item("Show All", #selector(NSApplication.unhideAllApplications(_:)), ""))
        appMenu.addItem(.separator())
        appMenu.addItem(item("Quit Spacemap", #selector(NSApplication.terminate(_:)), "q"))

        let editMenu = NSMenu(title: "Edit")
        editMenu.addItem(item("Undo", #selector(UndoManager.undo), "z"))
        editMenu.addItem(item("Redo", #selector(UndoManager.redo), "z", mask: [.command, .shift]))
        editMenu.addItem(.separator())
        editMenu.addItem(item("Cut", #selector(NSText.cut(_:)), "x"))
        editMenu.addItem(item("Copy", #selector(NSText.copy(_:)), "c"))
        editMenu.addItem(item("Paste", #selector(NSText.paste(_:)), "v"))
        editMenu.addItem(item("Delete", #selector(NSText.delete(_:)), ""))
        editMenu.addItem(item("Select All", #selector(NSResponder.selectAll(_:)), "a"))

        let viewMenu = NSMenu(title: "View")
        viewMenu.addItem(item("Hide Sidebar", #selector(toggleSettingsSidebar), "s", target: self, mask: [.command, .control]))

        let windowMenu = NSMenu(title: "Window")
        windowMenu.addItem(item("Minimize", #selector(NSWindow.performMiniaturize(_:)), "m"))
        windowMenu.addItem(item("Zoom", #selector(NSWindow.performZoom(_:)), ""))
        windowMenu.addItem(.separator())
        windowMenu.addItem(item("Bring All to Front", #selector(NSApplication.arrangeInFront(_:)), ""))

        let helpMenu = NSMenu(title: "Help")
        helpMenu.addItem(item("Spacemap Help", #selector(showSpacemapHelp), "", target: self))

        let appItem = NSMenuItem(title: "Spacemap", action: nil, keyEquivalent: "")
        appItem.submenu = appMenu
        let editItem = NSMenuItem(title: "Edit", action: nil, keyEquivalent: "")
        editItem.submenu = editMenu
        let viewItem = NSMenuItem(title: "View", action: nil, keyEquivalent: "")
        viewItem.submenu = viewMenu
        let windowItem = NSMenuItem(title: "Window", action: nil, keyEquivalent: "")
        windowItem.submenu = windowMenu
        let helpItem = NSMenuItem(title: "Help", action: nil, keyEquivalent: "")
        helpItem.submenu = helpMenu

        let mainMenu = NSMenu()
        mainMenu.addItem(appItem)
        mainMenu.addItem(editItem)
        mainMenu.addItem(viewItem)
        mainMenu.addItem(windowItem)
        mainMenu.addItem(helpItem)
        NSApp.windowsMenu = windowMenu
        NSApp.mainMenu = mainMenu
    }

}

/// One instance per user: a direct CLI-symlink/binary launch must not start a
/// second NSApplication (duplicate status items, taps, and a stolen socket).
/// Deep links are the forwarding channel because `spacemap://` already routes
/// to the running app through LaunchServices.
enum SingleInstanceGuard {
    static func existingInstance() -> NSRunningApplication? {
        guard let bundleIdentifier = Bundle.main.bundleIdentifier else { return nil }
        return NSRunningApplication
            .runningApplications(withBundleIdentifier: bundleIdentifier)
            .first { $0.processIdentifier != getpid() }
    }

    static func shouldExitForExistingInstance() -> Bool {
        existingInstance() != nil || SocketListener.isSocketLive(path: SpacemapCommand.socketPath)
    }

    static func forwardingURL(for argument: String) -> URL? {
        guard let target = CLIFlagTable.row(for: argument)?.target,
              case .deliver(_, let deepLink) = target,
              let deepLink else { return nil }
        return URL(string: deepLink)
    }

    /// Commands that can be delivered straight over the live socket; the deep
    /// link stays as a fallback when the probe or write fails.
    static func socketCommand(for argument: String) -> SpacemapCommand? {
        guard let target = CLIFlagTable.row(for: argument)?.target,
              case .deliver(let command, _) = target,
              command.socketByte != nil else { return nil }
        return command
    }

    static func forward(arguments: [String], socketPath: String = SpacemapCommand.socketPath) {
        let socketIsLive = SocketListener.isSocketLive(path: socketPath)
        for argument in arguments {
            if socketIsLive, let command = socketCommand(for: argument),
               let byte = command.socketByte {
                if SocketListener.sendCommand(to: socketPath, command: byte) {
                    continue
                }
                NSLog("spacemap/single-instance: socket forward failed for %@", argument)
            }
            guard let url = forwardingURL(for: argument) else { continue }
            if !NSWorkspace.shared.open(url) {
                NSLog("spacemap/single-instance: deep-link forward failed for %@", argument)
            }
        }
    }
}

@main
struct SpacemapEntry {
    // `NSApplication.delegate` is weak. Keep a guaranteed strong reference for
    // the whole lifetime of `app.run()`.
    private static var appDelegate: AppDelegate?

    static func main() {
        // DEBUG builds skip CLI handling so Xcode runs always launch the HUD;
        // release builds exit early for --version/--trigger/--space/--config.
        #if !DEBUG
        ConfigStore.silentMode = true
        if let status = CLI(yabaiService: YabaiClientImpl()).runIfRequested(arguments: CommandLine.arguments) {
            exit(status)
        }
        #endif

        if SingleInstanceGuard.shouldExitForExistingInstance() {
            SingleInstanceGuard.forward(arguments: CommandLine.arguments)
            exit(0)
        }

        let app = NSApplication.shared
        let delegate = AppDelegate()
        appDelegate = delegate
        app.delegate = delegate
        withExtendedLifetime(delegate) {
            app.run()
        }
    }
}
