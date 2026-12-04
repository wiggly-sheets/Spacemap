import SwiftUI

extension SettingsBehavior {
    var gestureSection: some View {
        Section(header: SettingsSectionHeader(title: "Trackpad").settingsAnchor("behavior.gestures")) {
            Picker("Swipe to Open", selection: $hudSwipeLaunch) {
                ForEach(HUDSwipeLaunch.allCases) { mode in
                    Text(mode.label).tag(mode)
                }
            }
            if hudSwipeLaunch != .off {
                Picker("Modifier", selection: $hudSwipeModifier) {
                    Text("Command (⌘)").tag(WindowDropFocusModifier.command)
                    Text("Option (⌥)").tag(WindowDropFocusModifier.option)
                    Text("Control (⌃)").tag(WindowDropFocusModifier.control)
                    Text("Shift (⇧)").tag(WindowDropFocusModifier.shift)
                }
                SettingsFootnote(text: "Hold the modifier and swipe two fingers sideways. Check nothing else uses the combination: Spacemap only listens.")
            }
            Picker("Swipe Sensitivity", selection: $hudSwipeSensitivity) {
                ForEach(HUDGestureSensitivity.allCases) { level in
                    Text(level.label).tag(level)
                }
            }
            Toggle("Invert Swipe Direction", isOn: $hudSwipeInverted)
            SettingsFootnote(text: "Off, swipes follow system scrolling. On reverses it. Sensitivity sets the travel needed. Over the HUD, sideways steps spaces and vertical steps rows.")
        }
    }
}
