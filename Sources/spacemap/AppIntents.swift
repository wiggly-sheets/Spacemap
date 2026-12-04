import AppKit
import AppIntents

/// Shortcuts actions. Each one drives an existing deep link, so the intent,
/// the link and the CLI flag can never drift apart.
private enum IntentLinks {
    static func open(_ url: String) async {
        await MainActor.run {
            guard let url = URL(string: url) else { return }
            NSWorkspace.shared.open(url)
        }
    }

    static func component(_ value: String) -> String {
        value.addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? value
    }
}

struct ToggleHUDIntent: AppIntent {
    static let title: LocalizedStringResource = "Toggle HUD"
    static let description = IntentDescription("Shows or hides the Spacemap HUD.")
    static var openAppWhenRun: Bool { true }

    func perform() async throws -> some IntentResult {
        await IntentLinks.open("spacemap://toggle-hud")
        return .result()
    }
}

struct FocusSpaceIntent: AppIntent {
    static let title: LocalizedStringResource = "Focus Space"
    static let description = IntentDescription("Jumps to a space by number, name, or a selector like next or recent.")
    static var openAppWhenRun: Bool { true }

    @Parameter(title: "Space", description: "A number, a space name, or next, prev, first, last, recent, mouse.")
    var space: String

    func perform() async throws -> some IntentResult {
        let selector = space.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !selector.isEmpty else { return .result() }
        await IntentLinks.open("spacemap://space/\(IntentLinks.component(selector))")
        return .result()
    }
}

struct ApplySpaceTemplateIntent: AppIntent {
    static let title: LocalizedStringResource = "Apply Space Template"
    static let description = IntentDescription("Applies a space template's layout and pins to the focused space.")
    static var openAppWhenRun: Bool { true }

    @Parameter(title: "Template")
    var name: String

    func perform() async throws -> some IntentResult {
        let template = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !template.isEmpty else { return .result() }
        await IntentLinks.open("spacemap://space-template/\(IntentLinks.component(template))")
        return .result()
    }
}

struct PinAppIntent: AppIntent {
    static let title: LocalizedStringResource = "Pin App to Space"
    static let description = IntentDescription("Opens an app on a chosen space from now on, using a runtime yabai rule.")
    static var openAppWhenRun: Bool { true }

    @Parameter(title: "App", description: "The app name as yabai reports it.")
    var app: String

    @Parameter(title: "Space", description: "Space number from 1 to 16.")
    var space: Int

    func perform() async throws -> some IntentResult {
        let name = app.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty, (1...16).contains(space) else { return .result() }
        await IntentLinks.open("spacemap://pin-app/\(space)/\(IntentLinks.component(name))")
        return .result()
    }
}

struct SpacemapAppShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: ToggleHUDIntent(),
            phrases: ["Toggle the HUD in \(.applicationName)"],
            shortTitle: "Toggle HUD",
            systemImageName: "rectangle.split.2x1"
        )
        AppShortcut(
            intent: FocusSpaceIntent(),
            phrases: ["Focus a space in \(.applicationName)"],
            shortTitle: "Focus Space",
            systemImageName: "square.grid.2x2"
        )
        AppShortcut(
            intent: ApplySpaceTemplateIntent(),
            phrases: ["Apply a space template in \(.applicationName)"],
            shortTitle: "Apply Template",
            systemImageName: "rectangle.3.group"
        )
        AppShortcut(
            intent: PinAppIntent(),
            phrases: ["Pin an app to a space in \(.applicationName)"],
            shortTitle: "Pin App",
            systemImageName: "pin"
        )
    }
}
