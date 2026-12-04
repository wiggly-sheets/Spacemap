import SwiftUI

/// Space pin and template editors. Split out so the behavior form stays under
/// the source line limit.
extension SettingsBehavior {
    var spacePinsSection: some View {
        Section(header: SettingsSectionHeader(title: "Space Pins", help: "Pinned apps open on their space. Spacemap adds runtime yabai rules and re-adds them after a restart; .yabairc is untouched.").settingsAnchor("behavior.spacePins")) {
            ForEach(spacePins.keys.sorted(), id: \.self) { app in
                HStack(spacing: 10) {
                    Text(app)
                        .lineLimit(1)
                        .truncationMode(.middle)
                    Spacer(minLength: 8)
                    spaceNumberField(spacePinBinding(app))
                    Button {
                        spacePins.removeValue(forKey: app)
                    } label: {
                        Image(systemName: "minus.circle")
                    }
                    .buttonStyle(.borderless)
                    .help("Remove pin")
                }
            }
            HStack(spacing: 10) {
                TextField("App name", text: $newPinApp)
                Menu {
                    ForEach(InstalledApps.names(), id: \.self) { name in
                        Button(name) { newPinApp = name }
                    }
                } label: {
                    Image(systemName: "square.grid.2x2")
                }
                .menuStyle(.borderlessButton)
                .fixedSize()
                .help("Pick an installed app")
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
    func spaceNumberField(_ binding: Binding<Int>) -> some View {
        HStack(spacing: 4) {
            TextField("Space", value: binding, format: .number)
                .frame(width: 44)
                .multilineTextAlignment(.trailing)
                .textFieldStyle(.roundedBorder)
            Stepper("", value: binding, in: SpaceLimits.maximum)
                .labelsHidden()
            if SpaceLimits.isBeyondStandard(binding.wrappedValue) {
                SettingsHelpBadge(text: SpaceLimits.beyondWarning, tint: .red)
            }
        }
        .fixedSize()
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
