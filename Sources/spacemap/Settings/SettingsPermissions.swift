import SwiftUI

/// Permissions live in General: they gate first-run setup, not advanced tuning.
struct SettingsPermissions: View {
    @State private var hasAccessibility = SystemPermissions.hasAccessibility
    @State private var hasScreenRecording = SystemPermissions.hasScreenRecording

    var body: some View {
        Section(header: SettingsSectionHeader(title: "Permissions", help: "After changing a permission, come back here; the status refreshes. macOS prompts once, then opens System Settings.\nScreen Recording is only needed for thumbnails and glyph strip previews.").settingsAnchor("general.permissions")) {
            VStack(alignment: .leading, spacing: 12) {
                PermissionRow(
                    title: SystemPermissions.accessibilityTitle,
                    detail: "Needed for hotkeys and window dragging.",
                    isGranted: hasAccessibility,
                    request: {
                        SystemPermissions.requestAccessibility()
                        PermissionDragWindowController.shared.show()
                        refresh()
                    },
                    openSettings: {
                        SystemPermissions.openAccessibilitySettings()
                        // Not gated on the badge: the trust bit stays true after
                        // a revocation, and the card is what helps a missing app.
                        PermissionDragWindowController.shared.show()
                    }
                )

                PermissionRow(
                    title: "Screen Recording",
                    detail: "Optional. Needed for thumbnail cells and glyph strip previews.",
                    isGranted: hasScreenRecording,
                    request: {
                        SystemPermissions.requestScreenRecordingOrOpenSettings()
                        refresh()
                    },
                    openSettings: {
                        SystemPermissions.openScreenRecordingSettings()
                        PermissionDragWindowController.shared.show(.screenRecording)
                    }
                )

                Button("Relaunch Spacemap") {
                    SystemPermissions.relaunch()
                }
                .liquidGlassButtonStyle()
            }
            .padding(.vertical, 4)
        }
        Section(header: SettingsSectionHeader(title: "Setup", help: "Reopens the welcome flow to change the hotkey, grid columns, cell style and number-key jump.").settingsAnchor("general.setup")) {
            Button("Run Setup Again") {
                OnboardingWindowController.shared.showFromCurrentConfig()
            }
            .liquidGlassButtonStyle()
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            refresh()
        }
    }

    private func refresh() {
        hasAccessibility = SystemPermissions.hasAccessibility
        hasScreenRecording = SystemPermissions.hasScreenRecording
    }
}

private struct PermissionRow: View {
    let title: String
    let detail: String
    let isGranted: Bool
    let request: () -> Void
    let openSettings: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Image(systemName: isGranted ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                    .foregroundColor(isGranted ? .green : .orange)
                Text(title)
                    .font(.system(size: 13, weight: .semibold))
                Spacer()
                Text(isGranted ? "Granted" : "Not Granted")
                    .font(.system(size: 12))
                    .foregroundColor(.secondary)
            }
            Text(detail)
                .font(.system(size: 12))
                .foregroundColor(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 8) {
                Button(isGranted ? "Open System Settings" : "Request Permission", action: isGranted ? openSettings : request)
                if !isGranted {
                    Button("Open System Settings", action: openSettings)
                }
            }
            .liquidGlassButtonStyle()
        }
    }
}
