import SwiftUI

/// Four short steps for a first launch. Permissions gate setup; the rest is
/// optional and can be changed later in Settings.
struct OnboardingView: View {
    private let config: SpacemapConfig
    private let onFinish: (String, Int, CellStyle, Bool) -> Void
    private let onLater: () -> Void

    @State private var step = 0
    @State private var hotkey: String
    @State private var cols: Int
    @State private var cellStyle: CellStyle
    @State private var jumpToSpace: Bool
    @State private var hasAccessibility = SystemPermissions.hasAccessibility
    @State private var hasScreenRecording = SystemPermissions.hasScreenRecording

    init(
        config: SpacemapConfig,
        onFinish: @escaping (String, Int, CellStyle, Bool) -> Void,
        onLater: @escaping () -> Void
    ) {
        self.config = config
        self.onFinish = onFinish
        self.onLater = onLater
        _hotkey = State(initialValue: Hotkey.hotkeyToString(config.hotkey))
        _cols = State(initialValue: min(max(config.cols, 1), 8))
        _cellStyle = State(initialValue: config.cellStyle)
        _jumpToSpace = State(initialValue: config.jumpToSpaceEnabled)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Welcome to Spacemap")
                    .font(.system(size: 22, weight: .semibold))
                Text("A few choices now; everything stays editable in Settings.")
                    .font(.system(size: 12))
                    .foregroundColor(.secondary)
            }

            HStack(spacing: 6) {
                ForEach(0..<4, id: \.self) { index in
                    Capsule()
                        .fill(index == step ? Color.accentColor : Color.secondary.opacity(0.25))
                        .frame(width: index == step ? 22 : 8, height: 4)
                }
                Spacer()
            }

            Group {
                switch step {
                case 0: permissionsStep
                case 1: hotkeyStep
                case 2: gridStep
                default: numbersStep
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)

            HStack {
                Button("Set Up Later") { onLater() }
                    .buttonStyle(.link)
                Spacer()
                if step > 0 {
                    Button("Back") { step -= 1 }
                }
                if step < 3 {
                    Button("Continue") { step += 1 }
                        .keyboardShortcut(.defaultAction)
                        .disabled(step == 0 && !hasAccessibility)
                } else {
                    Button("Finish") {
                        onFinish(hotkey, cols, cellStyle, jumpToSpace)
                    }
                    .keyboardShortcut(.defaultAction)
                }
            }
        }
        .padding(24)
        .frame(width: 540, height: 420)
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            hasAccessibility = SystemPermissions.hasAccessibility
            hasScreenRecording = SystemPermissions.hasScreenRecording
        }
    }

    private var permissionsStep: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Permissions")
                .font(.system(size: 15, weight: .semibold))
            Text("Accessibility is required: hotkeys, window dragging and the HUD need it. Screen Recording is optional and only used for thumbnails and previews.")
                .font(.system(size: 12))
                .foregroundColor(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            permissionRow(
                title: SystemPermissions.accessibilityTitle,
                granted: hasAccessibility,
                detail: "Required",
                request: {
                    SystemPermissions.requestAccessibility()
                    PermissionDragWindowController.shared.show()
                },
                settings: {
                    SystemPermissions.openAccessibilitySettings()
                    PermissionDragWindowController.shared.show()
                }
            )

            permissionRow(
                title: "Screen Recording",
                granted: hasScreenRecording,
                detail: "Optional",
                request: {
                    SystemPermissions.requestScreenRecordingOrOpenSettings()
                },
                settings: {
                    SystemPermissions.requestScreenRecordingOrOpenSettings()
                }
            )
        }
    }

    private var hotkeyStep: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Show the HUD")
                .font(.system(size: 15, weight: .semibold))
            Text("Press this anywhere to open the space grid. Leave ctrl+space if that is already taken by another app.")
                .font(.system(size: 12))
                .foregroundColor(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            TextField("ctrl+space", text: $hotkey)
                .textFieldStyle(.roundedBorder)
                .frame(width: 220)
        }
    }

    private var gridStep: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Grid")
                .font(.system(size: 15, weight: .semibold))
            Stepper("Columns: \(cols)", value: $cols, in: 1...8)
                .frame(width: 220)
            Picker("Cells", selection: $cellStyle) {
                Text("Rects").tag(CellStyle.rects)
                Text("Hybrid").tag(CellStyle.hybrid)
                Text("Icons").tag(CellStyle.icons)
                Text("Thumbnails").tag(CellStyle.thumbnails)
                Text("Simple").tag(CellStyle.simple)
            }
            .frame(width: 260)
            Text("Rows follow the number of spaces: extra spaces add a row.")
                .font(.system(size: 12))
                .foregroundColor(.secondary)
        }
    }

    private var numbersStep: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Keyboard")
                .font(.system(size: 15, weight: .semibold))
            Toggle("Jump to spaces with number keys", isOn: $jumpToSpace)
                .frame(width: 320)
            Text("Press 1 to 9 while the HUD is open. You can change this and add named jumps later.")
                .font(.system(size: 12))
                .foregroundColor(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func permissionRow(
        title: String,
        granted: Bool,
        detail: String,
        request: @escaping () -> Void,
        settings: @escaping () -> Void
    ) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Image(systemName: granted ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                    .foregroundColor(granted ? .green : .orange)
                Text(title).font(.system(size: 13, weight: .semibold))
                Text(detail).font(.system(size: 11)).foregroundColor(.secondary)
                Spacer()
                Text(granted ? "Granted" : "Not Granted")
                    .font(.system(size: 11))
                    .foregroundColor(.secondary)
            }
            HStack(spacing: 8) {
                Button(granted ? "Open System Settings" : "Request", action: request)
                if granted {
                    Button("Open System Settings", action: settings)
                } else {
                    Button("Open System Settings", action: settings)
                }
            }
            .liquidGlassButtonStyle()
        }
    }
}
