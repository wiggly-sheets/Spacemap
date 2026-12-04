import AppKit

final class DeepLinkService {
    private let hud: HUDWindowController
    private let themeStore: ThemeStore
    private let showSettings: () -> Void
    private let showMenu: () -> Void
    private let focusSpace: (SpaceFocusTarget) -> Void
    private let applyConfigPreset: (String) -> Bool
    private let applySpaceTemplate: (String) -> Bool
    private let pinApp: (String, Int) -> Bool
    private let checkForUpdates: () -> Void
    private let checkForFontUpdate: () -> Void
    private var isReady = false
    private var pendingActions: [DeepLinkAction] = []

    init(
        hud: HUDWindowController,
        themeStore: ThemeStore,
        showSettings: @escaping () -> Void,
        showMenu: @escaping () -> Void,
        focusSpace: @escaping (SpaceFocusTarget) -> Void = { _ in },
        applyConfigPreset: @escaping (String) -> Bool = { _ in false },
        applySpaceTemplate: @escaping (String) -> Bool = { _ in false },
        pinApp: @escaping (String, Int) -> Bool = { _, _ in false },
        checkForUpdates: @escaping () -> Void = {},
        checkForFontUpdate: @escaping () -> Void = {}
    ) {
        self.hud = hud
        self.themeStore = themeStore
        self.showSettings = showSettings
        self.showMenu = showMenu
        self.focusSpace = focusSpace
        self.applyConfigPreset = applyConfigPreset
        self.applySpaceTemplate = applySpaceTemplate
        self.pinApp = pinApp
        self.checkForUpdates = checkForUpdates
        self.checkForFontUpdate = checkForFontUpdate
    }

    func setReady(_ ready: Bool) {
        isReady = ready
        if ready {
            handlePendingDeepLinks()
        }
    }

    func handleDeepLink(_ action: DeepLinkAction) {
        switch action {
        case .toggleHUD:
            hud.toggle()
        case .pinHUD:
            hud.pin()
        case .settings:
            showSettings()
        case .menu:
            showMenu()
        case .config:
            _ = ConfigStore.load()
            NSWorkspace.shared.open(URL(fileURLWithPath: ConfigStore.configPath))
        case .themes:
            themeStore.reload()
            NSWorkspace.shared.open(themeStore.directory)
        case .update:
            checkForUpdates()
        case .updateFont:
            checkForFontUpdate()
        case .space(let target):
            focusSpace(target)
        case .configPreset(let name):
            if !applyConfigPreset(name) {
                NSLog("Spacemap: no preset named %@", name)
            }
        case .spaceTemplate(let name):
            if !applySpaceTemplate(name) {
                NSLog("Spacemap: no space template named %@", name)
            }
        case .pinApp(let app, let space):
            if !pinApp(app, space) {
                NSLog("Spacemap: could not pin %@ to space %d", app, space)
            }
        }
    }

    func handlePendingDeepLinks() {
        let actions = pendingActions
        pendingActions.removeAll()
        actions.forEach { handleDeepLink($0) }
    }

    private static let maxPendingActions = 16

    func open(urls: [URL]) {
        for url in urls {
            guard let action = DeepLinkAction(url: url) else {
                NSLog("Spacemap: ignored unsupported deep link scheme=%@ len=%d", url.scheme ?? "nil", url.absoluteString.count)
                continue
            }
            if isReady {
                handleDeepLink(action)
            } else {
                if pendingActions.count >= Self.maxPendingActions {
                    pendingActions.removeFirst()
                    NSLog("Spacemap: deep link queue full, dropped oldest")
                }
                pendingActions.append(action)
            }
        }
    }
}
