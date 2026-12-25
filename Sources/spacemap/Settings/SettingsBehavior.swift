import SwiftUI
import Foundation
import CoreGraphics
import AppKit
import Sparkle

struct SettingsBehavior: View {

    @State private var hotkeyRecorderCoordinator = HotkeyRecorderCoordinator()

    @Binding var hotkeyString: String
    @Binding var pinnedHotkeyString: String
    @Binding var glyphStripHotkeyString: String
    @Binding var hudKeys: HUDKeyBindings
    @Binding var hudPositionKind: HUDPositionKind
    @Binding var autoHideTimeout: Int
    @Binding var searchAutoHideTimeout: Int
    @Binding var gridGrowsPastMaxSpaces: Bool
    @Binding var jumpToSpaceEnabled: Bool
    @Binding var fuzzySpaceJumpEnabled: Bool
    @Binding var showSpaceNames: Bool
    @Binding var displayNavigationWrap: DisplayNavigationWrap
    @Binding var focusSpaceOnWindowDrop: WindowDropFocusMode
    @Binding var focusSpaceOnWindowDropModifier: WindowDropFocusModifier
    @Binding var showHUDOnSpaceChange: Bool
    @Binding var showHUDInteractionFeedback: Bool
    @Binding var hudAnimationsEnabled: Bool
    @Binding var hudAnimationStyle: HUDAnimationStyle
    @Binding var hudAnimationSpeed: HUDAnimationSpeed
    @Binding var hudSpaceTransition: HUDSpaceTransition
    @Binding var hudSearchMode: HUDSearchMode
    @Binding var hudSwipeLaunch: HUDSwipeLaunch
    @Binding var hudSwipeModifier: WindowDropFocusModifier
    @Binding var hudSwipeInverted: Bool
    @Binding var hudSwipeSensitivity: HUDGestureSensitivity
    @Binding var hudCreatesMissingSpaces: Bool
    @Binding var hudLeftClickAction: GlyphStripAction
    @Binding var hudRightClickAction: GlyphStripAction
    @Binding var hudMiddleClickAction: GlyphStripAction
    @Binding var hudEntranceStyle: HUDEntranceStyle
    @Binding var spacePins: [String: Int]
    @Binding var spaceTemplates: [String: SpaceTemplate]

    @State var newPinApp = ""
    @State var newPinSpace = 1
    @State var newTemplateName = ""
    @Binding var presence: AppPresence
    @Binding var menuBarDisplayMode: MenuBarDisplayMode
    @Binding var menuBarNearbyCount: Int
    @Binding var glyphStripMenuBarItem: Bool
    @Binding var updateMode: UpdateMode
    @Binding var appFontUpdateMode: AppFontUpdateMode


    let checkForUpdates: () -> Void

    /// What each placement means in practice. Settings and About always add a
    /// Dock icon while they are open, whatever this setting says.
    private var presenceSummary: String {
        switch presence {
        case .menuBar:
            return "Menu-bar icon only. No Dock icon while Spacemap runs in the background. Settings and About still appear in the Dock while open."
        case .dock:
            return "Dock icon only. The menu-bar icon is hidden. Use the Dock icon to reach Settings and Quit."
        case .both:
            return "Dock icon and menu-bar icon both stay visible. Use either one."
        case .none:
            return "No Dock icon and no menu-bar icon. Spacemap keeps running in the background. Settings and About still appear in the Dock while open."
        }
    }

    @State private var installedFontVersion = ""
    @State private var isCheckingFont = false
    @State private var fontStatus: String?


    enum Scope {
        case general, spacesRules, hud, hotkeys
    }

    let scope: Scope

    var body: some View {
        Group {
            if scope == .hotkeys {
                hotkeysSection
                hudKeySection
            }
if scope == .hud {
                hudSection
                navigationSection
                windowDropSection
                hudClickSection
                gestureSection
                animationSection
                searchSection
                feedbackSection
            }
            if scope == .spacesRules {
                spacePinsSection
                spaceTemplatesSection
            }
            if scope == .general {
                menuBarSection
                menuBarStripSection
                updatesSection
                appFontSection
            }
        }
    }

    private var hotkeysSection: some View {
        Section(header: SettingsSectionHeader(title: "Hotkeys", help: "Optional. Keeps the HUD open until a hotkey hides it. The glyph strip hotkey toggles the menu-bar strip.\nTyping a space name jumps to it. Needs space names shown.").settingsAnchor("behavior.hotkeys")) {
            HotkeyRecorder(
                label: "Hotkey",
                hotkey: $hotkeyString,
                coordinator: hotkeyRecorderCoordinator
            )
                .onChange(of: hotkeyString) { _, value in
                    if Self.matches(value, pinnedHotkeyString) {
                        pinnedHotkeyString = "none"
                    }
                    if Self.matches(value, glyphStripHotkeyString) {
                        glyphStripHotkeyString = "none"
                    }
                }
            HotkeyRecorder(
                label: "Pinned HUD Hotkey",
                hotkey: $pinnedHotkeyString,
                coordinator: hotkeyRecorderCoordinator
            )
                .onChange(of: pinnedHotkeyString) { _, value in
                    if Self.matches(value, hotkeyString) {
                        hotkeyString = "none"
                    }
                    if Self.matches(value, glyphStripHotkeyString) {
                        glyphStripHotkeyString = "none"
                    }
                }
            HotkeyRecorder(
                label: "Toggle Glyph Strip",
                hotkey: $glyphStripHotkeyString,
                coordinator: hotkeyRecorderCoordinator
            )
                .onChange(of: glyphStripHotkeyString) { _, value in
                    if Self.matches(value, hotkeyString) {
                        hotkeyString = "none"
                    }
                    if Self.matches(value, pinnedHotkeyString) {
                        pinnedHotkeyString = "none"
                    }
                }

            settingsToggle(
                "Jump to Spaces with Number Keys",
                isOn: $jumpToSpaceEnabled,
                help: "A digit focuses that space. With Create Missing Spaces on, skipped numbers are created up to 16."
            )


        }
    }

    private var hudKeySection: some View {
        Section(header: SettingsSectionHeader(title: "HUD Keys", help: "Defaults are vim keys and arrows. Click a shortcut and press any combination, including ⌘, ⌥, ⌃ or ⇧. Add Shortcut allows more than one; clear one to unbind it.").settingsAnchor("behavior.hudKeys")) {
            ForEach(HUDCommand.allCases, id: \.rawValue) { command in
                HUDKeyBindingEditor(
                    label: command.label,
                    bindings: Binding(
                        get: { hudKeys[command] },
                        set: { hudKeys[command] = $0 }
                    ),
                    coordinator: hotkeyRecorderCoordinator
                )
            }
        }
    }

    private var hudSection: some View {
        Section(header: SettingsSectionHeader(title: "Position", help: "Drag the HUD to reposition. Position is saved automatically.").settingsAnchor("behavior.hud")) {
            GlassSegmentedPicker("HUD Position", selection: $hudPositionKind, options: [
                (title: "Center", value: .center),
                (title: "Top", value: .top),
                (title: "Bottom", value: .bottom),
                (title: "Custom", value: .custom),
            ])

            if case .custom = hudPositionKind {
            }


        }
    }

    private var navigationSection: some View {
        Section(header: SettingsSectionHeader(title: "Navigation").settingsAnchor("behavior.navigation")) {
            GlassSegmentedPicker("Display Navigation", selection: $displayNavigationWrap, options: [
                (title: "Wrap Within Display", value: .within),
                (title: "Wrap Between Displays", value: .between),
            ], help: displayNavigationWrap == .within
                ? "Keeps navigation within the display containing the focused space."
                : "Allows navigation to wrap from one display's spaces into another's.")
            settingsToggle("Create Missing Spaces on Jumps", isOn: $hudCreatesMissingSpaces, help: "Jumps past the last space create the gap first, then focus the target.")
        }
    }

    private var windowDropSection: some View {
        Section(header: SettingsSectionHeader(title: "Window Drop").settingsAnchor("behavior.windowDrop")) {
            Picker(selection: $focusSpaceOnWindowDrop) {
                Text("Never").tag(WindowDropFocusMode.never)
                Text("Always").tag(WindowDropFocusMode.always)
                Text("While Holding Modifier").tag(WindowDropFocusMode.modifier)
            } label: {
                SettingsHelpLabel("Focus Space After Window Drop", help: focusSpaceOnWindowDrop == .modifier
                    ? "Switches to the destination only when the selected modifier is held while dropping."
                    : "Controls whether the destination space is focused after a dragged window is moved.")
            }
            .pickerStyle(.menu)

            if focusSpaceOnWindowDrop == .modifier {
                Picker("Required Modifier", selection: $focusSpaceOnWindowDropModifier) {
                    Text("Command (⌘)").tag(WindowDropFocusModifier.command)
                    Text("Fn").tag(WindowDropFocusModifier.function)
                    Text("Option (⌥)").tag(WindowDropFocusModifier.option)
                    Text("Control (⌃)").tag(WindowDropFocusModifier.control)
                    Text("Shift (⇧)").tag(WindowDropFocusModifier.shift)
                }
                .pickerStyle(.menu)
            }
        }
    }

    private var hudClickSection: some View {
        Section(header: SettingsSectionHeader(title: "Space Clicks", help: "What clicking a space cell in the HUD does. Destroy has no confirmation.").settingsAnchor("behavior.hudClicks")) {
            SpaceActionPicker(label: "Left Click", selection: $hudLeftClickAction, actions: SpaceActionPicker.hudActions)
            SpaceActionPicker(label: "Right Click", selection: $hudRightClickAction, actions: SpaceActionPicker.hudActions)
            SpaceActionPicker(label: "Middle Click", selection: $hudMiddleClickAction, actions: SpaceActionPicker.hudActions)
        }
    }

    private var animationSection: some View {
        Section(header: SettingsSectionHeader(title: "Animations", help: "How the HUD arrives and leaves: slide from a screen edge, or scale, grow and contract from 85%, 55% and 120%.\nNatural is a calm ease. Springy overshoots and bounces back. Snappy is a quick ease out.\nStretches or shortens every HUD animation. Regular is the reference length.\nSpace Transition controls how focus moving between spaces looks: fade, slide or none.").settingsAnchor("behavior.animations")) {
            settingsToggle("HUD Animations", isOn: $hudAnimationsEnabled, help: "Animates the HUD fade, highlights and add/delete changes. Off makes them instant.")
            if hudAnimationsEnabled {
                Picker("Entrance", selection: $hudEntranceStyle) {
                    ForEach(HUDEntranceStyle.allCases) { style in
                        Text(style.label).tag(style)
                    }
                }
                .pickerStyle(.menu)

                Picker("Motion", selection: $hudAnimationStyle) {
                    ForEach(HUDAnimationStyle.allCases) { style in
                        Text(style.label).tag(style)
                    }
                }
                .pickerStyle(.menu)

                Picker("Speed", selection: $hudAnimationSpeed) {
                    ForEach(HUDAnimationSpeed.allCases) { speed in
                        Text(speed.label).tag(speed)
                    }
                }
                .pickerStyle(.menu)

                Picker("Space Transition", selection: $hudSpaceTransition) {
                    ForEach(HUDSpaceTransition.allCases) { transition in
                        Text(transition.label).tag(transition)
                    }
                }
                .pickerStyle(.menu)
            }

        }
    }

    private var searchSection: some View {
        Section(header: SettingsSectionHeader(title: "Search", help: "The search key opens a query. Off, the key does nothing. Space names win when a name is unique.").settingsAnchor("behavior.search")) {
            settingsToggle(
                "Search",
                isOn: Binding(
                    get: { hudSearchMode != .off },
                    set: { on in
                        hudSearchMode = on ? (hudSearchMode == .off ? .smart : hudSearchMode) : .off
                    }
                ),
                help: "The search key opens a query. Off, the key does nothing and the options below hide."
            )

            if hudSearchMode != .off {
                settingsToggle(
                    "Space Names",
                    isOn: Binding(
                        get: { hudSearchMode.searchesSpaceNames },
                        set: { on in
                            fuzzySpaceJumpEnabled = true
                            hudSearchMode = .mode(spaceNames: on, windows: hudSearchMode.searchesWindows)
                        }
                    ),
                    help: "A unique space name jumps straight there and wins over window matches."
                )
                .disabled(!showSpaceNames)
                .padding(.leading, 12)

                settingsToggle(
                    "Windows and Apps",
                    isOn: Binding(
                        get: { hudSearchMode.searchesWindows },
                        set: { on in
                            hudSearchMode = .mode(spaceNames: hudSearchMode.searchesSpaceNames, windows: on)
                        }
                    ),
                    help: "Lists matching windows while you type."
                )
                .padding(.leading, 12)
            }

            stepper("Search Auto-hide (s) (0 = until done):", value: $searchAutoHideTimeout, range: 0...60)
        }
    }

    private var feedbackSection: some View {
        Section(header: SettingsSectionHeader(title: "Feedback").settingsAnchor("behavior.feedback")) {
            settingsToggle("Show HUD on Space Change", isOn: $showHUDOnSpaceChange, help: "Shows the HUD whenever yabai changes spaces, including changes triggered by skhd.")

            settingsToggle("Show HUD Feedback", isOn: $showHUDInteractionFeedback, help: "Draws typed numbers and messages over the HUD. Actions still run when hidden.")
            stepper("Auto-hide Timeout (s) (0 = disabled):", value: $autoHideTimeout, range: 0...60)
        }
    }

    private var menuBarSection: some View {
        Section(header: SettingsSectionHeader(title: "Menu Bar", help: "Shows the configured workspace grid as dots, highlighting the focused space.\nDraws each space's window layout in the menu bar, one horizontal row.").settingsAnchor("behavior.menuBar")) {
            Picker(selection: $presence) {
                Text("Menu Bar").tag(AppPresence.menuBar)
                Text("Dock").tag(AppPresence.dock)
                Text("Dock and Menu Bar").tag(AppPresence.both)
                Text("Neither").tag(AppPresence.none)
            } label: {
                SettingsHelpLabel("Show Spacemap In", help: presenceSummary)
            }

            if presence.showsMenuBar {
                Picker("Menu Bar Display", selection: $menuBarDisplayMode) {
                    Text("Icon").tag(MenuBarDisplayMode.icon)
                    Text("Space Dots").tag(MenuBarDisplayMode.dots)
                    Text("Current Space").tag(MenuBarDisplayMode.current)
                    Text("Nearby Spaces").tag(MenuBarDisplayMode.nearby)
                    Text("All Spaces").tag(MenuBarDisplayMode.all)
                }

                if menuBarDisplayMode == .nearby {
                    stepper("Nearby Space Count", value: $menuBarNearbyCount, range: 1...16)
                }

            }

        }
    }

    private var menuBarStripSection: some View {
        Section(header: SettingsSectionHeader(title: "Menu Bar Icon", help: "Turn off in Glyph Strip > General to remove it; off returns it to the floating strip.").settingsAnchor("behavior.menuBarStrip")) {
            settingsToggle("Show Glyph Strip in Menu Bar", isOn: $glyphStripMenuBarItem, help: "Makes the strip a menu-bar item. Shape, glass, free placement and vertical layouts stop applying.")
            if glyphStripMenuBarItem {
            }
        }
    }

    private var updatesSection: some View {
        Section(header: SettingsSectionHeader(title: "Updates").settingsAnchor("behavior.updates")) {
            GlassSegmentedPicker("Automatic Updates", selection: $updateMode, options: [
                (title: "Auto", value: .auto),
                (title: "Notify", value: .notify),
                (title: "Off", value: .off),
            ])

            Button("Check for Updates…") {
                checkForUpdates()
            }
            .liquidGlassButtonStyle()
        }
    }

    private var appFontSection: some View {
        Section(header: SettingsSectionHeader(title: "App Font", help: "Auto checks GitHub once a day for sketchybar-app-font updates.").settingsAnchor("behavior.appFont")) {
            GlassSegmentedPicker("Font Update Mode", selection: $appFontUpdateMode, options: [
                (title: "Manual", value: .manual),
                (title: "Auto", value: .auto),
            ])

            HStack {
                Text(installedFontVersion.isEmpty
                    ? "Current: bundled version"
                    : "Current: \(installedFontVersion)")
                Spacer()
                Button("Check for Update") {
                    checkForFontUpdate()
                }
                .disabled(isCheckingFont)
                .liquidGlassButtonStyle()
                if let fontStatus {
                    SettingsHelpBadge(text: fontStatus)
                }
            }
        }
        .onAppear {
            installedFontVersion = ConfigStore.load().appFont.installedVersion
        }
    }

    private func checkForFontUpdate() {
        isCheckingFont = true
        fontStatus = "Checking for updates…"
        let installedTag = ConfigStore.load().appFont.installedVersion
        let hadFace = AppGlyphFont.load() != nil
        installedFontVersion = installedTag
        Task {
            let status: String
            do {
                switch try await AppFontUpdater.runCheck(installedTag: installedTag) {
                case .upToDate(let tag):
                    // Same persistence as the auto path: the check happened,
                    // even though nothing installed.
                    AppFontUpdater.recordCheck(installedTag: nil)
                    status = "Up to date (\(tag))"
                case .updated(let info):
                    AppFontUpdater.recordCheck(installedTag: info.tag)
                    status = "Updated to \(info.tag)"
                    installedFontVersion = info.tag
                    if hadFace {
                        AppFontUpdater.relaunchIfGlyphStripUsesFont(ConfigStore.load())
                    }
                }
            } catch {
                // Failures record nothing so the next check retries.
                status = "Update failed: \(error.localizedDescription)"
            }
            await MainActor.run {
                fontStatus = status
                isCheckingFont = false
            }
        }
    }


    static func matches(_ lhs: String, _ rhs: String) -> Bool {
        guard let left = Hotkey.parseHotkey(lhs),
              let right = Hotkey.parseHotkey(rhs),
              !left.isDisabled,
              !right.isDisabled else { return false }
        return hotkeyIdentity(left) == hotkeyIdentity(right)
    }

    /// Function keys report `.maskSecondaryFn` when pressed on some keyboards
    /// but parse without it from `f1`; treat both spellings as the same
    /// binding so duplicate detection stays consistent.
    static func hotkeyIdentity(_ hotkey: HotkeyConfig) -> String {
        Hotkey.bindingIdentity(hotkey)
    }
}
