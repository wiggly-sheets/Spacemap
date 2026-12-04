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
            Toggle("Invert Swipe Direction", isOn: $hudSwipeInverted)
            SettingsFootnote(text: "Swipes follow your system scrolling direction. Turn this on to flip which way steps spaces and opens the HUD. Over the open HUD, sideways swipes step spaces and up or down swipes step rows.")
        }
    }
}
