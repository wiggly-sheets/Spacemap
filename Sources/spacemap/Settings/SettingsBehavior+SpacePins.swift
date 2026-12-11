import SwiftUI
import UniformTypeIdentifiers

/// Space pin and template editors. Split out so the behavior form stays under
/// the source line limit.
extension SettingsBehavior {
    var spacePinsSection: some View {
        Section(header: SettingsSectionHeader(title: "Space Pins", help: "Pinned apps open on their space. Spacemap adds runtime yabai rules and re-adds them after a restart; .yabairc is untouched.").settingsAnchor("behavior.spacePins")) {
            ForEach(spacePins.keys.sorted(), id: \.self) { app in
                LabeledContent {
                    HStack(spacing: 8) {
                        spaceNumberField(spacePinBinding(app))
                        Button {
                            spacePins.removeValue(forKey: app)
                        } label: {
                            Image(systemName: "minus.circle")
                        }
                        .buttonStyle(.borderless)
                        .help("Remove pin")
                        .accessibilityLabel("Remove pin")
                    }
                } label: {
                    Label(app, systemImage: "app")
                        .lineLimit(1)
                        .truncationMode(.middle)
                }
            }
            HStack(spacing: 8) {
                Button {
                    chooseApp()
                } label: {
                    Label(newPinApp.isEmpty ? "Choose App…" : newPinApp, systemImage: "folder")
                }
                .help("Choose an app in Finder")
                Spacer(minLength: 8)
                spaceNumberField($newPinSpace)
                Button("Add") {
                    let name = newPinApp.trimmingCharacters(in: .whitespacesAndNewlines)
                    guard !name.isEmpty else { return }
                    spacePins[name] = min(max(newPinSpace, SpaceLimits.maximum.lowerBound), SpaceLimits.maximum.upperBound)
                    newPinApp = ""
                }
                .disabled(newPinApp.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
            if spacePins.values.contains(where: SpaceLimits.isBeyondStandard) {
                Label(SpaceLimits.beyondWarning, systemImage: "exclamationmark.triangle.fill")
                    .font(.caption)
                    .foregroundStyle(.red)
            }
            if !spacePins.isEmpty {
                Text(SpacePinRules.rules(for: spacePins)
                    .map { "rule \($0.label): app=^\(SpacePinRules.regexEscaped($0.app))$ space=\($0.space)" }
                    .joined(separator: "\n"))
                    .font(.caption.monospaced())
                    .textSelection(.enabled)
                    .foregroundStyle(.secondary)
            }
        }
    }

    /// Space number you can type or step. Values above the macOS limit keep a
    /// red marker because yabai has to work around it.
    /// The Finder picker, so a pin never depends on typing a name exactly.
    private func chooseApp() {
        let panel = NSOpenPanel()
        panel.title = "Choose an App to Pin"
        panel.prompt = "Pin"
        panel.directoryURL = URL(fileURLWithPath: "/Applications")
        panel.allowedContentTypes = [.applicationBundle]
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        if panel.runModal() == .OK, let url = panel.url {
            newPinApp = url.deletingPathExtension().lastPathComponent
        }
    }

    func spaceNumberField(_ binding: Binding<Int>) -> some View {
        SpaceNumberField(value: binding)
    }

    var spaceTemplatesSection: some View {
        Section(header: SettingsSectionHeader(title: "Space Templates", help: "A template sets the focused space's layout and pins its apps there. Apply by hotkey, --space-template NAME or spacemap://space-template/ link.").settingsAnchor("behavior.spaceTemplates")) {
            ForEach(spaceTemplates.keys.sorted(), id: \.self) { name in
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text(name)
                        Spacer()
                        Button {
                            spaceTemplates.removeValue(forKey: name)
                        } label: {
                            Image(systemName: "minus.circle")
                        }
                        .buttonStyle(.borderless)
                        .help("Remove template")
                        .accessibilityLabel("Remove template")
                    }
                    HStack {
                        Picker("Layout", selection: layoutBinding(name)) {
                            Text("BSP").tag(SpaceLayout.bsp)
                            Text("Stack").tag(SpaceLayout.stack)
                            Text("Float").tag(SpaceLayout.float)
                        }
                        .pickerStyle(.segmented)
                        TextField("Hotkey", text: hotkeyBinding(name))
                            .frame(width: 110)
                    }
                    TextField("Pinned apps, comma separated", text: pinsBinding(name))
                        .textFieldStyle(.roundedBorder)
                }
            }
            HStack {
                TextField("Template name", text: $newTemplateName)
                Button("Add") {
                    let name = newTemplateName.trimmingCharacters(in: .whitespacesAndNewlines)
                    guard !name.isEmpty else { return }
                    spaceTemplates[name] = SpaceTemplate()
                    newTemplateName = ""
                }
                .disabled(newTemplateName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
        }
    }

    func spacePinBinding(_ app: String) -> Binding<Int> {
        Binding(
            get: { spacePins[app] ?? 1 },
            set: { spacePins[app] = min(max($0, SpaceLimits.maximum.lowerBound), SpaceLimits.maximum.upperBound) }
        )
    }

    func layoutBinding(_ name: String) -> Binding<SpaceLayout> {
        Binding(
            get: { spaceTemplates[name]?.layout ?? .bsp },
            set: { spaceTemplates[name]?.layout = $0 }
        )
    }

    func hotkeyBinding(_ name: String) -> Binding<String> {
        Binding(
            get: { spaceTemplates[name]?.hotkey ?? "" },
            set: { spaceTemplates[name]?.hotkey = $0 }
        )
    }

    func pinsBinding(_ name: String) -> Binding<String> {
        Binding(
            get: { spaceTemplates[name]?.pins.joined(separator: ", ") ?? "" },
            set: { text in
                spaceTemplates[name]?.pins = text
                    .split(separator: ",")
                    .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
                    .filter { !$0.isEmpty }
            }
        )
    }

}
