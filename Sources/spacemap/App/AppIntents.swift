import AppIntents
import AppKit
import Foundation

/// What the Shortcuts actions accept. Kept plain so the rules can be tested
/// without running an intent.
enum IntentRules {
    static let selectors: Set<String> = ["prev", "next", "first", "last", "recent", "mouse"]

    static func spaceIndex(_ raw: String) -> Int? {
        guard let index = Int(raw.trimmingCharacters(in: .whitespaces)), SpaceLimits.maximum.contains(index) else {
            return nil
        }
        return index
    }

    /// Numbers, the named selectors yabai understands, or a space name.
    static func spaceSelector(_ raw: String) -> String? {
        let value = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !value.isEmpty, value.count <= 64 else { return nil }
        if let index = spaceIndex(value) { return String(index) }
        return value.lowercased()
    }

    static func layout(_ raw: String) -> String? {
        let value = raw.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return ["bsp", "stack", "float"].contains(value) ? value : nil
    }

    static func appName(_ raw: String) -> String? {
        let value = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !value.isEmpty, value.count <= 64 else { return nil }
        return value
    }

    static func templateName(_ raw: String) -> String? {
        let value = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !value.isEmpty, value.count <= 64 else { return nil }
        return value
    }
}

enum IntentFailure: Error, CustomLocalizedStringResourceConvertible {
    case invalidSpace
    case invalidSelector
    case invalidLayout
    case invalidName
    case yabaiUnavailable
    case yabaiFailed(String)
    case needsConfirmation

    var localizedStringResource: LocalizedStringResource {
        switch self {
        case .invalidSpace: return "Use a space number from 1 through 16."
        case .invalidSelector: return "Use a space number, a space name, or prev, next, first, last, recent, mouse."
        case .invalidLayout: return "Use bsp, stack, float, or cycle."
        case .invalidName: return "Enter a name of 64 characters or fewer."
        case .yabaiUnavailable: return "yabai is not installed or not running."
        case .yabaiFailed(let message): return LocalizedStringResource("yabai reported: \(message)")
        case .needsConfirmation: return "Turn on Confirm before destroying a space."
        }
    }
}

/// Intent-side yabai calls. The app's own client is tuned for the HUD; these
/// actions only need one blocking command and its output.
private enum IntentYabai {
    static var path: String? {
        ["/opt/homebrew/bin/yabai", "/usr/local/bin/yabai", "/run/current-system/sw/bin/yabai"]
            .first { FileManager.default.isExecutableFile(atPath: $0) }
    }

    @discardableResult
    static func run(_ arguments: [String]) throws -> String {
        guard path != nil else { throw IntentFailure.yabaiUnavailable }
        return try run(path!, arguments)
    }

    static func run(_ executable: String, _ arguments: [String]) throws -> String {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: executable)
        process.arguments = arguments
        let output = Pipe()
        process.standardOutput = output
        process.standardError = Pipe()
        try process.run()
        let data = output.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        let text = String(decoding: data, as: UTF8.self)
        guard process.terminationStatus == 0 else {
            let line = text.split(separator: "\n").last.map(String.init) ?? "command failed"
            throw IntentFailure.yabaiFailed(line)
        }
        return text
    }

    static func spaces() throws -> [[String: Any]] {
        guard let path else { throw IntentFailure.yabaiUnavailable }
        let raw = try run(path, ["-m", "query", "--spaces"])
        guard let spaces = try JSONSerialization.jsonObject(with: Data(raw.utf8)) as? [[String: Any]] else {
            throw IntentFailure.yabaiFailed("unreadable space list")
        }
        return spaces
    }

    static func spaceExists(_ index: Int) throws -> Bool {
        try spaces().contains { ($0["index"] as? Int) == index }
    }

    static func focusedLayout() throws -> String {
        guard let path else { throw IntentFailure.yabaiUnavailable }
        let raw = try run(path, ["-m", "query", "--spaces", "--space"])
        let object = try JSONSerialization.jsonObject(with: Data(raw.utf8)) as? [String: Any]
        return (object?["layout"] as? String) ?? "bsp"
    }
}

private enum IntentLinks {
    static func open(_ url: String) async {
        guard let url = URL(string: url) else { return }
        _ = await MainActor.run { NSWorkspace.shared.open(url) }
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
    static let description = IntentDescription("Focuses a space by number, name, or prev, next, first, last, recent, mouse.")
    static var openAppWhenRun: Bool { true }

    @Parameter(title: "Space")
    var space: String

    func perform() async throws -> some IntentResult {
        guard let selector = IntentRules.spaceSelector(space) else { throw IntentFailure.invalidSelector }
        await IntentLinks.open("spacemap://space/\(IntentLinks.component(selector))")
        return .result()
    }
}

struct ApplySpaceTemplateIntent: AppIntent {
    static let title: LocalizedStringResource = "Apply Space Template"
    static let description = IntentDescription("Applies a space template to the focused space.")
    static var openAppWhenRun: Bool { true }

    @Parameter(title: "Template")
    var name: String

    func perform() async throws -> some IntentResult {
        guard let name = IntentRules.templateName(name) else { throw IntentFailure.invalidName }
        await IntentLinks.open("spacemap://space-template/\(IntentLinks.component(name))")
        return .result()
    }
}

struct PinAppIntent: AppIntent {
    static let title: LocalizedStringResource = "Pin App to Space"
    static let description = IntentDescription("Opens an app on a chosen space by adding a yabai rule.")
    static var openAppWhenRun: Bool { true }

    @Parameter(title: "App")
    var app: String

    @Parameter(title: "Space")
    var space: Int

    func perform() async throws -> some IntentResult {
        guard let app = IntentRules.appName(app) else { throw IntentFailure.invalidName }
        guard SpaceLimits.maximum.contains(space) else { throw IntentFailure.invalidSpace }
        await IntentLinks.open("spacemap://pin-app/\(space)/\(IntentLinks.component(app))")
        return .result()
    }
}

struct SetLayoutIntent: AppIntent {
    static let title: LocalizedStringResource = "Set Space Layout"
    static let description = IntentDescription("Sets the focused space to bsp, stack, float, or cycles to the next layout.")
    static var openAppWhenRun: Bool { false }

    @Parameter(title: "Layout", default: "cycle")
    var layout: String

    func perform() async throws -> some IntentResult & ProvidesDialog {
        let requested = layout.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        var target: String
        if requested == "cycle" {
            let next = ["bsp": "stack", "stack": "float", "float": "bsp"]
            target = next[try IntentYabai.focusedLayout()] ?? "bsp"
        } else if let value = IntentRules.layout(requested) {
            target = value
        } else {
            throw IntentFailure.invalidLayout
        }
        try IntentYabai.run(["-m", "space", "--layout", target])
        return .result(dialog: IntentDialog("Layout set to \(target)."))
    }
}

struct MoveFocusedWindowIntent: AppIntent {
    static let title: LocalizedStringResource = "Move Window to Space"
    static let description = IntentDescription("Moves the focused window to a space.")
    static var openAppWhenRun: Bool { false }

    @Parameter(title: "Space")
    var space: Int

    func perform() async throws -> some IntentResult & ProvidesDialog {
        guard SpaceLimits.maximum.contains(space), try IntentYabai.spaceExists(space) else {
            throw IntentFailure.invalidSpace
        }
        try IntentYabai.run(["-m", "window", "--space", String(space)])
        return .result(dialog: IntentDialog("Moved the window to space \(space)."))
    }
}

struct CreateSpaceIntent: AppIntent {
    static let title: LocalizedStringResource = "Create Space"
    static let description = IntentDescription("Creates a new space at the end of the focused display.")
    static var openAppWhenRun: Bool { false }

    func perform() async throws -> some IntentResult & ProvidesDialog {
        try IntentYabai.run(["-m", "space", "--create"])
        return .result(dialog: "Created a space.")
    }
}

struct DestroySpaceIntent: AppIntent {
    static let title: LocalizedStringResource = "Destroy Space"
    static let description = IntentDescription("Destroys the focused space. Its windows move to a neighbour.")
    static var openAppWhenRun: Bool { false }

    @Parameter(title: "Confirm", default: false)
    var confirm: Bool

    func perform() async throws -> some IntentResult & ProvidesDialog {
        guard confirm else { throw IntentFailure.needsConfirmation }
        try IntentYabai.run(["-m", "space", "--destroy"])
        return .result(dialog: "Destroyed the focused space.")
    }
}

struct GetSpaceStatusIntent: AppIntent {
    static let title: LocalizedStringResource = "Get Space Status"
    static let description = IntentDescription("Returns the focused space and how many spaces exist.")
    static var openAppWhenRun: Bool { false }

    func perform() async throws -> some IntentResult & ReturnsValue<String> & ProvidesDialog {
        let spaces = try IntentYabai.spaces()
        let focused = spaces.first { ($0["has-focus"] as? Bool) == true }?["index"] as? Int
        let summary = "\(spaces.count) spaces, focused on \(focused.map(String.init) ?? "unknown")"
        return .result(value: summary, dialog: IntentDialog(stringLiteral: summary))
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
