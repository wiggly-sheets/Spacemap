import Foundation

/// One action vocabulary shared by the CLI and the `spacemap://` scheme, so a
/// flag can never drift from its link. Link shapes:
/// `spacemap://toggle-hud`, `spacemap://space/next`, `spacemap://pin-app/4/Safari`.
enum DeepLinkAction: Equatable {
    case toggleHUD
    case pinHUD
    case settings
    case menu
    case config
    case themes
    case update
    case updateFont
    case space(SpaceFocusTarget)
    case configPreset(String)
    case spaceTemplate(String)
    case pinApp(app: String, space: Int)

    init?(url: URL) {
        guard url.scheme?.lowercased() == "spacemap" else { return nil }
        guard url.query == nil, url.fragment == nil else { return nil }

        // Opaque form: spacemap:settings
        guard let host = url.host?.lowercased(), !host.isEmpty else {
            guard let opaque = url.absoluteString.split(separator: ":", maxSplits: 1).last else { return nil }
            let name = opaque.trimmingCharacters(in: CharacterSet(charactersIn: "/")).lowercased()
            guard !name.isEmpty, !name.contains("/"),
                  let action = Self.simpleAction(named: name) else { return nil }
            self = action
            return
        }

        let components = url.pathComponents
            .filter { $0 != "/" }
            .map { $0.removingPercentEncoding ?? $0 }
        switch host {
        case "space":
            guard components.count == 1,
                  let target = SpaceFocusTarget(argument: components[0]) else { return nil }
            self = .space(target)
        case "space-template":
            guard components.count == 1 else { return nil }
            let name = components[0].trimmingCharacters(in: .whitespacesAndNewlines)
            guard !name.isEmpty, name.count <= 64 else { return nil }
            self = .spaceTemplate(name)
        case "pin-app":
            guard components.count == 2, let space = Int(components[0]), SpaceLimits.maximum.contains(space) else { return nil }
            let name = components[1].trimmingCharacters(in: .whitespacesAndNewlines)
            guard !name.isEmpty, name.count <= 64 else { return nil }
            self = .pinApp(app: name, space: space)
        case "config-preset", "preset":
            guard components.count == 1,
                  ConfigPresetStore.sanitizedName(components[0]) != nil else { return nil }
            self = .configPreset(components[0])
        default:
            guard components.isEmpty,
                  let action = Self.simpleAction(named: host) else { return nil }
            self = action
        }
    }

    private static func simpleAction(named name: String) -> DeepLinkAction? {
        switch name {
        case "toggle-hud": return .toggleHUD
        case "pin-hud": return .pinHUD
        case "settings": return .settings
        case "menu": return .menu
        case "config": return .config
        case "themes": return .themes
        case "update": return .update
        case "update-font": return .updateFont
        default: return nil
        }
    }
}
