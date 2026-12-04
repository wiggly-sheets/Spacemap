import SwiftUI

/// Space pin and template editors. Split out so the behavior form stays under
/// the source line limit.
extension SettingsBehavior {
    var spacePinsSection: some View {
        Section(header: SettingsSectionHeader(title: "Space Pins").settingsAnchor("behavior.spacePins")) {
            ForEach(spacePins.keys.sorted(), id: \.self) { app in
                HStack {
                    Text(app)
                    Spacer()
                    Stepper(
                        "\(spacePins[app] ?? 1)",
                        value: Binding(
                            get: { spacePins[app] ?? 1 },
                            set: { spacePins[app] = $0 }
                        ),
                        in: 1...16
                    )
                    .labelsHidden()
                    Text("\(spacePins[app] ?? 1)")
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                    Button {
                        spacePins.removeValue(forKey: app)
                    } label: {
                        Image(systemName: "minus.circle")
                    }
                    .buttonStyle(.borderless)
                    .help("Remove pin")
                }
            }
            HStack {
                TextField("App name", text: $newPinApp)
                Stepper("\(newPinSpace)", value: $newPinSpace, in: 1...16)
                Button("Add") {
                    let name = newPinApp.trimmingCharacters(in: .whitespacesAndNewlines)
                    guard !name.isEmpty else { return }
                    spacePins[name] = newPinSpace
                    newPinApp = ""
                }
                .disabled(newPinApp.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
            if !spacePins.isEmpty {
                Text(SpacePinRules.rules(for: spacePins)
                    .map { "rule \($0.label): app=^\(SpacePinRules.regexEscaped($0.app))$ space=\($0.space)" }
                    .joined(separator: "\n"))
                    .font(.caption.monospaced())
                    .textSelection(.enabled)
                    .foregroundStyle(.secondary)
            }
            SettingsFootnote(text: "A pinned app opens on its space. Spacemap adds the rule to the running yabai and re-adds it after a yabai restart; your .yabairc is not changed.")
        }
    }

    var spaceTemplatesSection: some View {
        Section(header: SettingsSectionHeader(title: "Space Templates").settingsAnchor("behavior.spaceTemplates")) {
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
            SettingsFootnote(text: "A template sets the focused space's layout and pins its apps there. Apply it with its HUD hotkey, spacemap --space-template NAME, or a spacemap://space-template/ link. The hotkey uses the same syntax as [hudKeys].")
        }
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
