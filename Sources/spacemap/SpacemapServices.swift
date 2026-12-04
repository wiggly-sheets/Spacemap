import AppKit
import Foundation
import ServiceManagement
import Sparkle

final class SpacemapServices {
    let yabaiService: YabaiService
    let configStore: ConfigStore
    let themeStore: ThemeStore
    let themeCatalog: ThemeCatalogService
    let sparkleController: SPUStandardUpdaterController
    let fileManager: FileManagerProtocol
    let process: ProcessProtocol
    let workspace: WorkspaceProtocol
    let alertsService: AlertsService
    lazy var menubarService: MenubarHandler = MenubarHandler(
        yabaiService: yabaiService,
        onToggleHUD: { [weak self] in self?.hud.toggle() },
        onShowAbout: { [weak self] in self?.showAboutWindow() },
        onShowSettings: { [weak self] in self?.showSettingsWindow() },
        onInstallCLI: { [weak self] in self?.installCommandLineTools() },
        onCheckForUpdates: { [weak self] in self?.checkForUpdates() },
        onRestartApp: { [weak self] in self?.restartApp() },
        onGetConfig: { [weak self] in self?.currentConfig ?? SpacemapConfig.default },
        onSetLoginAtLogin: { [weak self] in self?.setLoginAtLogin(enabled: $0) },
        onChangeSpaceNameProfile: { [weak self] index in self?.changeSpaceNameProfile(index: index) }
    )
    lazy var settingsService: SettingsService = SettingsService(
        yabaiService: yabaiService,
        themeStore: themeStore,
        themeCatalog: themeCatalog,
        checkForUpdates: { [weak self] in self?.checkForUpdates() },
        restoreFloatingPanels: { [weak self] in self?.glyphStrip.present() },
        restingActivationPolicy: { [weak self] in
            (self?.currentConfig.presence.showsDock ?? false) ? .regular : .accessory
        }
    )
    private(set) lazy var glyphStrip = GlyphStripPanelController(
        yabaiService: yabaiService,
        themeStore: themeStore
    )
    lazy var cliToolsService = CLIToolsService(
        onUpdateSparkleConfig: { [weak self] updateMode in self?.updateSparkleConfig(updateMode: updateMode) },
        sparkleController: sparkleController
    )
    lazy var deepLinkService: DeepLinkService = {
        DeepLinkService(
            hud: hud,
            themeStore: themeStore,
            showSettings: { [weak self] in self?.showSettingsWindow() },
            showMenu: { [weak self] in self?.showMenubarMenu() },
            focusSpace: { [weak self] target in
                guard let self, self.yabaiService.focusSpace(target) else { return }
                self.hud.show()
            },
            applyConfigPreset: { [weak self] name in
                guard let self else { return false }
                let store = ConfigPresetStore(
                    directory: ConfigPresetStore.defaultDirectory,
                    configPath: self.configStore.configPath
                )
                guard store.apply(name) else { return false }
                self.hud.reloadConfig()
                return true
            },
            applySpaceTemplate: { [weak self] name in
                self?.applySpaceTemplate(name) ?? false
            },
            pinApp: { [weak self] app, space in
                guard let self else { return false }
                _ = ConfigStore.updateConfig { config in
                    config.spacePins[app] = space
                }
                self.hud.reloadConfig()
                return true
            },
            checkForUpdates: { [weak self] in self?.checkForUpdates() },
            checkForFontUpdate: { [weak self] in self?.checkForFontUpdate() }
        )
    }()
    private(set) lazy var hotkeyHandler = HotkeyHandler(
        hud: hud,
        glyphStrip: glyphStrip
    )
    private(set) lazy var hud: HUDWindowController = HUDWindowController(services: self)
    init(
        yabaiService: YabaiService? = nil,
        configStore: ConfigStore? = nil,
        themeStore: ThemeStore? = nil,
        sparkleController: SPUStandardUpdaterController? = nil,
        fileManager: FileManagerProtocol? = nil,
        process: ProcessProtocol? = nil,
        workspace: WorkspaceProtocol? = nil,
        alertsService: AlertsService? = nil
    ) {
        self.yabaiService = yabaiService ?? YabaiClientImpl()
        self.configStore = configStore ?? ConfigStore()
        self.themeStore = themeStore ?? ThemeStore()
        self.themeCatalog = ThemeCatalogService(themeStore: self.themeStore)
        self.sparkleController = sparkleController ?? SPUStandardUpdaterController(
            startingUpdater: false,
            updaterDelegate: nil,
            userDriverDelegate: nil
        )
        self.fileManager = fileManager ?? FileManager.default
        self.process = process ?? Process()
        self.workspace = workspace ?? (NSWorkspace.shared as WorkspaceProtocol)
        self.alertsService = alertsService ?? AlertsServiceImpl()
        // Cross-surface drag: the strip resolves drops onto HUD cells, and the
        // HUD holds its auto-hide timer while the strip drag is live.
        glyphStrip.hudSpaceAtPoint = { [weak self] _ in
            self?.hud.externalDropTarget
        }
        glyphStrip.onDragActive = { [weak self] active in
            self?.hud.setExternalDragActive(active)
        }
        glyphStrip.onDragSourceSpace = { [weak self] space in
            self?.hud.setExternalDragSourceSpace(space)
        }
        glyphStrip.onDropCompleted = { [weak self] in
            self?.hud.refresh()
            self?.refreshMenubarPreview()
        }
    }
    var currentConfig: SpacemapConfig {
        get { configStore.load() }
        set {
            guard ConfigStore.saveConfigReportingResult(newValue) else {
                showConfigSaveError()
                return
            }
        }
    }
    var configPath: String { configStore.configPath }
    func setupMenubar() { menubarService.setupMenubar() }
    func showMenubarMenu() { menubarService.showMenubarMenu() }
    func applyMenubarVisibility(config: SpacemapConfig) { menubarService.applyMenubarVisibility(config: config) }

    /// Applies where Spacemap appears at rest: the Dock policy and the menu
    /// bar item. Windows still switch to `.regular` while Settings is open.
    func applyPresence(config: SpacemapConfig) {
        // Settings and About are regular windows; keep the Dock icon while one
        // is open even when the resting presence has no Dock icon.
        let hasRegularWindow = NSApp.windows.contains { $0.isVisible && $0.canBecomeKey }
        NSApp.setActivationPolicy(config.presence.showsDock || hasRegularWindow ? .regular : .accessory)
        menubarService.applyMenubarVisibility(config: config)
    }
    func refreshMenubarPreview(config: SpacemapConfig? = nil) { menubarService.refreshMenubarPreview(config: config) }
    func applyGlyphStrip(config: SpacemapConfig) { glyphStrip.update(config: config) }
    func refreshGlyphStrip() { glyphStrip.refresh() }
    func applyMenubarIcon(to item: NSStatusItem) { menubarService.applyMenubarIcon(to: item) }
    func hotkeyMenuString(_ hotkey: HotkeyConfig) -> String { menubarService.hotkeyMenuString(hotkey) }
    func restartHotkeys(config: SpacemapConfig) { hotkeyHandler.restartHotkeys(config: config) }
    func stopHotkeys() { hotkeyHandler.stopHotkeys() }
    func checkApplicationLocation() { cliToolsService.checkApplicationLocation() }
    func showMoveToApplicationsDialog() { cliToolsService.showMoveToApplicationsDialog() }
    func moveToApplications() { cliToolsService.moveToApplications() }
    func showFirstLaunchLaunchAtLoginPrompt() { cliToolsService.showFirstLaunchLaunchAtLoginPrompt() }
    func showFirstLaunchUpdatePreferencePrompt() { cliToolsService.showFirstLaunchUpdatePreferencePrompt() }
    func setLoginAtLogin(enabled: Bool) { cliToolsService.setLoginAtLogin(enabled: enabled) }
    func ensureCommandLineTools(
        allowAuthorizationPrompt: Bool,
        showSuccessAlert: Bool = false,
        forceAuthorizationPrompt: Bool = false
    ) {
        cliToolsService.ensureCommandLineTools(
            allowAuthorizationPrompt: allowAuthorizationPrompt,
            showSuccessAlert: showSuccessAlert,
            forceAuthorizationPrompt: forceAuthorizationPrompt
        )
    }
    func promptForCLIInstallAuthorization() { cliToolsService.promptForCLIInstallAuthorization() }
    func installCLISymlinkWithAuthorization() { cliToolsService.installCLISymlinkWithAuthorization() }
    func showCLIInstallAlert(style: NSAlert.Style, message: String, information: String) {
        cliToolsService.showCLIInstallAlert(style: style, message: message, information: information)
    }
    func showSettingsWindow() { settingsService.showSettingsWindow() }
    func showAboutWindow() { settingsService.showAboutWindow() }
    func installCommandLineTools() { cliToolsService.installCommandLineTools() }
    func checkForUpdates() { cliToolsService.checkForUpdates() }
    /// Applies a named template to the focused space: its layout, and pins
    /// that open each listed app on that space.
    @discardableResult
    func applySpaceTemplate(_ name: String) -> Bool {
        let config = currentConfig
        guard let template = config.spaceTemplates[name],
              let focused = yabaiService.queryFocusedSpaceIndex() else { return false }
        yabaiService.setSpaceLayout(template.layout)
        if !template.pins.isEmpty {
            _ = ConfigStore.updateConfig { config in
                for app in template.pins { config.spacePins[app] = focused }
            }
            hud.reloadConfig()
        }
        hud.show()
        return true
    }

    func checkForFontUpdate() {
        let installedTag = ConfigStore.load().appFont.installedVersion
        let hadFace = AppGlyphFont.load() != nil
        Task {
            do {
                switch try await AppFontUpdater.runCheck(installedTag: installedTag) {
                case .upToDate:
                    AppFontUpdater.recordCheck(installedTag: nil)
                case .updated(let info):
                    AppFontUpdater.recordCheck(installedTag: info.tag)
                    if hadFace {
                        AppFontUpdater.relaunchIfGlyphStripUsesFont(ConfigStore.load())
                    }
                }
            } catch {
                NSLog("spacemap/AppFont: update check failed — \(error.localizedDescription)")
            }
        }
    }
    func restartApp() { cliToolsService.restartApp() }
    func toggleLoginAtLogin() { cliToolsService.toggleLoginAtLogin() }
    func handleDeepLink(_ action: DeepLinkAction) { deepLinkService.handleDeepLink(action) }
    func openDeepLinks(_ urls: [URL]) { deepLinkService.open(urls: urls) }
    func setDeepLinksReady() { deepLinkService.setReady(true) }
    func handlePendingDeepLinks() { deepLinkService.handlePendingDeepLinks() }
    func configureSparkleUpdater(updateMode: UpdateMode) {
        SparkleConfig.configureSparkleUpdater(controller: sparkleController, updateMode: updateMode)
    }
    func updateSparkleConfig(updateMode: UpdateMode) { configureSparkleUpdater(updateMode: updateMode) }
    func showYabaiAlert() { alertsService.showYabaiAlert() }
    func showYabaiUntrustedAlert(detail: String, refusing: Bool) { alertsService.showYabaiUntrustedAlert(detail: detail, refusing: refusing) }
    func isMRUSpacesEnabled() -> Bool { alertsService.isMRUSpacesEnabled() }
    func showMRUAlert() { alertsService.showMRUAlert() }
    func showSeparateSpacesAlert() { alertsService.showSeparateSpacesAlert() }
    func changeSpaceNameProfile(index: Int) {
        var updated: SpacemapConfig?
        let saved = ConfigStore.updateConfig { config in
            guard (0..<config.spaceNameProfiles.count).contains(index) else { return }
            config.activeSpaceNameProfileIndex = index
            config.spaceNames = config.spaceNameProfiles[index].spaceNames
            updated = config
        }
        guard saved else {
            showConfigSaveError()
            return
        }
        guard let config = updated else { return }
        refreshMenubarPreview(config: config)
        applyGlyphStrip(config: config)
        refreshGlyphStrip()
        hud.reloadConfig()
        NotificationCenter.default.post(name: .spaceNameProfileChanged, object: nil)
    }

    private func showConfigSaveError() {
        // Reuse the lifecycle's policy-aware alert path (temporarily regular,
        // then restore `.prohibited` unless another window needs it).
        showCLIInstallAlert(
            style: .warning,
            message: NSLocalizedString("Could not save settings", comment: "Config save failure alert title"),
            information: SettingsView.saveFailureMessage
        )
    }
    func makeSocketListener(
        socketPath: String,
        healthInterval: Int,
        onRefresh: @escaping () -> Void,
        onShow: @escaping () -> Void,
        onToggle: @escaping () -> Void,
        onSettings: @escaping () -> Void,
        onReloadConfig: @escaping () -> Void = {},
        onUpdate: @escaping () -> Void = {},
        onUpdateFont: @escaping () -> Void = {}
    ) -> SocketListener {
        SocketListener(
            socketPath: socketPath,
            healthInterval: healthInterval,
            onRefresh: onRefresh,
            onShow: onShow,
            onToggle: onToggle,
            onSettings: onSettings,
            onReloadConfig: onReloadConfig,
            onUpdate: onUpdate,
            onUpdateFont: onUpdateFont
        )
    }
}
