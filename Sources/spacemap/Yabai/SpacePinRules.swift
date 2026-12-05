import Foundation

/// One pinned app: its name pattern and the space it belongs on.
struct SpacePinRule: Equatable {
    let app: String
    let space: Int

    var label: String {
        "\(SpacePinRules.labelPrefix)\(SpacePinRules.slug(app))-\(space)"
    }

    /// Arguments for `yabai -m rule ...`, without the binary path.
    var arguments: [String] {
        [
            "-m", "rule", "--add",
            "label=\(label)",
            "app=^\(SpacePinRules.regexEscaped(app))$",
            "space=\(space)"
        ]
    }
}

/// Builds the runtime yabai rules behind `[spacePins]`. Rules live in the
/// running yabai only; Spacemap re-adds them at launch and after a yabai
/// restart, and never writes the user's `.yabairc`.
enum SpacePinRules {
    static let labelPrefix = "spacemap-pin-"

    static func rules(for pins: [String: Int]) -> [SpacePinRule] {
        pins.compactMap { app, space in
            let name = app.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !name.isEmpty, SpaceLimits.maximum.contains(space) else { return nil }
            return SpacePinRule(app: name, space: space)
        }
        .sorted { ($0.app, $0.space) < ($1.app, $1.space) }
    }

    /// App names are matched with a regex, so every metacharacter is escaped.
    static func regexEscaped(_ app: String) -> String {
        var escaped = ""
        for character in app {
            if #"\\.^$|?*+()[]{}"#.contains(character) {
                escaped.append("\\")
            }
            escaped.append(character)
        }
        return escaped
    }

    /// Label-safe form of an app name, so removal can find the rule again.
    static func slug(_ app: String) -> String {
        var slug = ""
        for character in app.lowercased() {
            if character.isLetter || character.isNumber {
                slug.append(character)
            } else if !slug.hasSuffix("-") {
                slug.append("-")
            }
        }
        slug = slug.trimmingCharacters(in: CharacterSet(charactersIn: "-"))
        return slug.isEmpty ? "app" : slug
    }
}
