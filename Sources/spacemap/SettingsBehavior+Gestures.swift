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
                SettingsFootnote(text: "Hold the modifier and swipe two fingers sideways to open or close the HUD. Check no other app or system gesture uses this combination first: Spacemap only listens and does not block the swipe.")
            }
            Picker("Swipe Sensitivity", selection: $hudSwipeSensitivity) {
                ForEach(HUDGestureSensitivity.allCases) { level in
                    Text(level.label).tag(level)
                }
            }
            Toggle("Ignore System Scroll Direction", isOn: $hudSwipeInverted)
            SettingsFootnote(text: "Off, swipes follow your system scrolling direction. Turn it on to keep Spacemap's swipes opposite to the system setting. Swipe Sensitivity sets how far a swipe must travel. Over the open HUD, sideways swipes step spaces and up or down swipes step rows.")
        }
    }
}
