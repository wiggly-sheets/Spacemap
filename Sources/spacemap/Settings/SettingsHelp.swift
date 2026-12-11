import SwiftUI

/// Title line with its help marker beside it.
struct SettingsHelpLabel: View {
    let title: String
    let help: String

    init(_ title: String, help: String) {
        self.title = title
        self.help = help
    }

    var body: some View {
        HStack(spacing: 6) {
            Text(LocalizedStringKey(stringLiteral: title))
            SettingsHelpBadge(text: help)
        }
    }
}

/// Small info marker: hover shows the tooltip, a click pins the text.
struct SettingsHelpBadge: View {
    let text: String
    var tint: Color = .secondary
    @State private var isShowingPopover = false

    var body: some View {
        Button { isShowingPopover.toggle() } label: {
            Image(systemName: "info.circle")
                .font(.footnote)
                .foregroundStyle(tint)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
            .popover(isPresented: $isShowingPopover, arrowEdge: .bottom) {
                Text(LocalizedStringKey(stringLiteral: text))
                    .font(.callout)
                    .padding(12)
                    .frame(maxWidth: 280, alignment: .leading)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .help(text)
            .accessibilityLabel(text)
    }
}

func settingsToggle(
    _ title: String,
    isOn: Binding<Bool>,
    help: String
) -> some View {
    Toggle(isOn: isOn) {
        SettingsHelpLabel(title, help: help)
    }
    .controlSize(.mini)
}

struct DiagnosticStatusRow: View {
    let title: String
    let isHealthy: Bool?

    var body: some View {
        HStack(spacing: 10) {
            Circle()
                .fill(statusColor)
                .frame(width: 10, height: 10)
            Text(LocalizedStringKey(stringLiteral: title))
            Spacer()
            Text(LocalizedStringKey(stringLiteral: statusText))
                .foregroundStyle(.secondary)
        }
        .accessibilityElement(children: .combine)
    }

    private var statusColor: Color {
        guard let isHealthy else { return .secondary }
        return isHealthy ? .green : .red
    }

    private var statusText: String {
        guard let isHealthy else { return "Checking…" }
        return isHealthy ? "Running" : "Unavailable"
    }
}

/// Named glass finishes, with saved values outside the curated list kept
/// visible so an old config never loses its look silently.
struct SpaceNumberField: View {
    @Binding var value: Int

    var body: some View {
        HStack(spacing: 8) {
            TextField("", value: $value, format: .number)
                .frame(width: 52)
                .multilineTextAlignment(.trailing)
                .textFieldStyle(.roundedBorder)
            Stepper("", value: $value, in: SpaceLimits.maximum)
                .labelsHidden()
            if SpaceLimits.isBeyondStandard(value) {
                SettingsHelpBadge(text: SpaceLimits.beyondWarning, tint: .red)
            }
        }
        .fixedSize()
    }
}

struct GlassFinishPicker: View {
    let label: String
    let style: HUDGlassStyle
    @Binding var selection: Int

    var body: some View {
        Picker(label, selection: $selection) {
            ForEach(GlassFinishes.all(for: style)) { finish in
                Text(finish.name).tag(finish.index)
            }
            if !GlassFinishes.isCurated(selection, style: style) {
                Text(GlassFinishes.name(for: selection, style: style)).tag(selection)
            }
        }
    }
}

