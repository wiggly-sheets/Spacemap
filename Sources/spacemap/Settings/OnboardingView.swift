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

    private var reduceMotion: Bool {
        NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
    }

    private let steps = ["Permissions", "Hotkey", "Grid", "Keyboard"]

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
        VStack(spacing: 0) {
            header
                .padding(.horizontal, 28)
                .padding(.top, 24)
                .padding(.bottom, 20)

            Divider().opacity(0.6)

            ScrollView {
                Group {
                    switch step {
                    case 0: permissionsStep
                    case 1: hotkeyStep
                    case 2: gridStep
                    default: numbersStep
                    }
                }
                .padding(.horizontal, 28)
                .padding(.vertical, 22)
                .frame(maxWidth: .infinity, alignment: .topLeading)
                .id(step)
                .transition(reduceMotion ? .opacity : .asymmetric(
                    insertion: .opacity.combined(with: .offset(x: 10)),
                    removal: .opacity
                ))
            }

            Divider().opacity(0.6)

            footer
                .padding(.horizontal, 24)
                .padding(.vertical, 16)
        }
        .frame(width: 600, height: 480)
        .background(Color(nsColor: .windowBackgroundColor))
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.18), value: step)
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            hasAccessibility = SystemPermissions.hasAccessibility
            hasScreenRecording = SystemPermissions.hasScreenRecording
        }
    }

    // MARK: Chrome

    private var header: some View {
        HStack(spacing: 14) {
            Image(systemName: "rectangle.split.2x1.fill")
                .font(.system(size: 20, weight: .medium))
                .foregroundStyle(Color.onAccent)
                .frame(width: 42, height: 42)
                .background(
                    LinearGradient(
                        colors: [Color.accentColor, Color.accentColor],
                        startPoint: .top,
                        endPoint: .bottom
                    ),
                    in: RoundedRectangle(cornerRadius: 11, style: .continuous)
                )

            VStack(alignment: .leading, spacing: 2) {
                Text("SPACEMAP")
                    .font(.caption.weight(.semibold))
                    .tracking(1.4)
                    .foregroundStyle(.tertiary)
                Text(steps[step])
                    .font(.system(size: 20, weight: .semibold))
            }

            Spacer()

            Text("Step \(step + 1) of \(steps.count)")
                .font(.subheadline.weight(.medium))
                .foregroundStyle(.secondary)
                .padding(.horizontal, 9)
                .padding(.vertical, 4)
                .background(.quaternary.opacity(0.5), in: Capsule())
        }
    }

    private var footer: some View {
        HStack(spacing: 12) {
            Button("Set Up Later") { onLater() }
                .buttonStyle(.link)
                .keyboardShortcut(.cancelAction)
                .font(.callout)

            Spacer()

            HStack(spacing: 6) {
                ForEach(0..<steps.count, id: \.self) { index in
                    Circle()
                        .fill(index == step ? Color.accentColor : Color.secondary.opacity(0.28))
                        .frame(width: 6, height: 6)
                }
            }
            .padding(.trailing, 6)

            if step > 0 {
                Button("Back") { step -= 1 }
                    .controlSize(.large)
            }

            if step < steps.count - 1 {
                Button("Continue") { step += 1 }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
                    .keyboardShortcut(.defaultAction)
                    .disabled(step == 0 && !hasAccessibility)
            } else {
                Button("Finish") { onFinish(hotkey, cols, cellStyle, jumpToSpace) }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
                    .keyboardShortcut(.defaultAction)
            }
        }
    }

    private func stepIntro(_ text: String) -> some View {
        Text(text)
            .font(.callout)
            .foregroundStyle(.secondary)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.bottom, 2)
    }

    private func card<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        content()
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(.separator.opacity(0.5), lineWidth: 1)
            )
    }

    // MARK: Steps

    private var permissionsStep: some View {
        VStack(alignment: .leading, spacing: 10) {
            stepIntro("Spacemap needs Accessibility for hotkeys, window dragging and the HUD. Screen Recording is optional and only used for thumbnails and previews.")
            permissionCard(
                title: SystemPermissions.accessibilityTitle,
                detail: "Hotkeys, window dragging and the HUD",
                badge: "Required",
                granted: hasAccessibility,
                accent: .accentColor,
                request: {
                    SystemPermissions.requestAccessibility()
                    PermissionDragWindowController.shared.show()
                },
                settings: {
                    SystemPermissions.openAccessibilitySettings()
                    PermissionDragWindowController.shared.show()
                }
            )
            permissionCard(
                title: "Screen Recording",
                detail: "Thumbnail cells and glyph strip previews",
                badge: "Optional",
                granted: hasScreenRecording,
                accent: .secondary,
                request: { SystemPermissions.requestScreenRecordingOrOpenSettings() },
                settings: { SystemPermissions.requestScreenRecordingOrOpenSettings() }
            )
            if !hasAccessibility {
                Label("Turn on Spacemap in System Settings, then come back here.", systemImage: "info.circle")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .padding(.top, 2)
            }
        }
    }

    private var hotkeyStep: some View {
        VStack(alignment: .leading, spacing: 14) {
            stepIntro("Press this combination anywhere to open the space grid. If another app already uses ctrl+space, record something else.")
            card {
                VStack(alignment: .leading, spacing: 8) {
                    Text("SHOW THE HUD")
                        .font(.caption.weight(.semibold))
                        .tracking(1.1)
                        .foregroundStyle(.tertiary)
                    TextField("ctrl+space", text: $hotkey)
                        .textFieldStyle(.plain)
                        .font(.system(size: 16, weight: .medium, design: .monospaced))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 10)
                        .background(.quaternary.opacity(0.4), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                }
            }
            Label("Leave it empty for no hotkey; the menu bar icon still opens it.", systemImage: "keyboard")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
    }

    private var gridStep: some View {
        VStack(alignment: .leading, spacing: 14) {
            stepIntro("Pick how many spaces sit in a row. Rows grow as you add spaces, so nothing is hidden.")
            card {
                VStack(alignment: .leading, spacing: 14) {
                    HStack {
                        Text("Columns")
                            .font(.callout.weight(.medium))
                        Spacer()
                        Stepper(value: $cols, in: 1...8) {
                            Text("\(cols)")
                                .font(.system(size: 13, weight: .semibold, design: .monospaced))
                                .frame(minWidth: 18)
                        }
                        .fixedSize()
                    }
                    HStack(spacing: 4) {
                        ForEach(0..<cols, id: \.self) { _ in
                            RoundedRectangle(cornerRadius: 3, style: .continuous)
                                .fill(Color.accentColor.opacity(0.22))
                                .frame(width: 20, height: 14)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 3, style: .continuous)
                                        .strokeBorder(Color.accentColor.opacity(0.35), lineWidth: 1)
                                )
                        }
                    }
                    Divider().opacity(0.5)
                    Picker("Cells", selection: $cellStyle) {
                        Text("Rects").tag(CellStyle.rects)
                        Text("Hybrid").tag(CellStyle.hybrid)
                        Text("Icons").tag(CellStyle.icons)
                        Text("Thumbnails").tag(CellStyle.thumbnails)
                        Text("Simple").tag(CellStyle.simple)
                    }
                    .pickerStyle(.segmented)
                }
            }
            Label("Thumbnails need Screen Recording; the other styles do not.", systemImage: "rectangle.on.rectangle")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
    }

    private var numbersStep: some View {
        VStack(alignment: .leading, spacing: 14) {
            stepIntro("Jump straight to a space without aiming. Numbers stay inactive unless you turn this on.")
            card {
                VStack(alignment: .leading, spacing: 12) {
                    Toggle(isOn: $jumpToSpace) {
                        Text("Jump with number keys")
                            .font(.callout.weight(.medium))
                    }
                    .toggleStyle(.switch)
                    HStack(spacing: 6) {
                        ForEach(1...5, id: \.self) { number in
                            Text("\(number)")
                                .font(.system(size: 12, weight: .medium, design: .monospaced))
                                .frame(width: 26, height: 24)
                                .background(.quaternary.opacity(0.55), in: RoundedRectangle(cornerRadius: 5, style: .continuous))
                                .opacity(jumpToSpace ? 1 : 0.4)
                        }
                        Text("…")
                            .font(.callout)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            Label("Named jumps and window search are set up later in Settings.", systemImage: "textformat")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
    }

    private func permissionCard(
        title: String,
        detail: String,
        badge: String,
        granted: Bool,
        accent: Color,
        request: @escaping () -> Void,
        settings: @escaping () -> Void
    ) -> some View {
        card {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: granted ? "checkmark.circle.fill" : "circle.dashed")
                    .font(.system(size: 18))
                    .foregroundStyle(granted ? Color.green : accent)
                    .padding(.top, 1)

                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 8) {
                        Text(title)
                            .font(.headline)
                        Text(badge.uppercased())
                            .font(.caption.weight(.semibold))
                            .tracking(0.6)
                            .foregroundStyle(.secondary)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(.quaternary.opacity(0.45), in: Capsule())
                        Spacer()
                        if granted {
                            Text("Granted")
                                .font(.caption.weight(.medium))
                                .foregroundStyle(.green)
                        }
                    }
                    Text(detail)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
            HStack(spacing: 8) {
                Button(granted ? "Review in System Settings" : "Open System Settings", action: settings)
                    .controlSize(.small)
                if !granted {
                    Button("Request", action: request)
                        .buttonStyle(.borderedProminent)
                        .controlSize(.small)
                }
            }
            .padding(.leading, 30)
            .padding(.top, 8)
        }
    }
}
