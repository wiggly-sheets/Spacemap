import SwiftUI

/// One jump target inside a settings pane. `id` is the anchor applied to the
/// matching `Section`; `title` is the sidebar label; `keywords` are the
/// control names a search should find it by.
struct SettingsSubsection: Identifiable, Hashable {
    let id: String
    let title: String
    var keywords: [String] = []

    /// Everything a query is matched against, lowercased.
    var searchText: String {
        ([title] + keywords).joined(separator: " ").lowercased()
    }
}

/// Matches a settings search query against labelled keywords.
enum SettingsSearch {
    /// True when every whitespace-separated token appears in `text`.
    static func matches(query: String, text: String) -> Bool {
        let tokens = query.lowercased()
            .split(whereSeparator: { $0.isWhitespace })
            .map(String.init)
        guard !tokens.isEmpty else { return true }
        return tokens.allSatisfy { text.contains($0) }
    }
}

extension SettingsSubsection {
    /// Sidebar heading, so a long pane reads in labelled chunks.
    var group: String {
        switch id {
        case "behavior.menuBar", "behavior.menuBarStrip": return "Menu Bar"
        case "behavior.updates", "behavior.appFont": return "App"
        case "grid": return "Layout"
        case "spaceNames.names", "spaceNames.profiles": return "Names"
        case "behavior.spacePins", "behavior.spaceTemplates": return "Rules"
        case "appearance.hud", "appearance.spaces", "appearance.themeEditor": return "Appearance"
        case "behavior.hud", "behavior.navigation", "behavior.windowDrop",
             "behavior.hudClicks", "behavior.gestures": return "Interaction"
        case "behavior.animations": return "Motion"
        case "behavior.search": return "Search"
        case "behavior.feedback": return "Feedback"
        case "glyphStrip.general", "glyphStrip.contents": return "Contents"
        case "glyphStrip.appearance", "glyphStrip.themeEditor", "glyphStrip.hover": return "Looks"
        case "glyphStrip.clicks": return "Actions"
        case "behavior.hotkeys", "behavior.hudKeys": return "Shortcuts"
        case "general.permissions", "general.setup", "advanced.permissions": return "Setup"
        case "advanced.diagnostics": return "Diagnostics"
        case "advanced.presets": return "Configuration"
        default: return "More"
        }
    }
}

extension SettingsView.SidebarSection {
    var subsections: [SettingsSubsection] {
        switch self {
        case .general:
            return [
                SettingsSubsection(
                    id: "general.permissions",
                    title: "Permissions",
                    keywords: ["accessibility", "permission", "screen recording", "trust"]
                ),
                SettingsSubsection(
                    id: "general.setup",
                    title: "Setup",
                    keywords: ["setup", "welcome", "onboarding", "first run", "wizard", "hotkey", "grid"]
                ),
                SettingsSubsection(
                    id: "behavior.menuBar",
                    title: "Menu Bar",
                    keywords: ["menu bar", "icon", "display mode", "nearby count", "show spacemap", "status item"]
                ),
                SettingsSubsection(
                    id: "behavior.menuBarStrip",
                    title: "Menu Bar Icon",
                    keywords: ["glyph strip", "menu bar item", "strip", "compact"]
                ),
                SettingsSubsection(
                    id: "behavior.updates",
                    title: "Updates",
                    keywords: ["update", "sparkle", "automatic", "font update"]
                ),
                SettingsSubsection(
                    id: "behavior.appFont",
                    title: "App Font",
                    keywords: ["font", "app font", "glyph", "sketchybar"]
                ),
            ]
        case .spaces:
            return [
                SettingsSubsection(
                    id: "grid",
                    title: "Grid",
                    keywords: ["grid", "spaces", "columns", "rows", "max spaces", "show mode", "multi-monitor", "cell style", "thumbnails", "scale", "spacing"]
                ),
                SettingsSubsection(
                    id: "spaceNames.names",
                    title: "Space Names",
                    keywords: ["space names", "names", "label", "rename"]
                ),
                SettingsSubsection(
                    id: "spaceNames.profiles",
                    title: "Profiles",
                    keywords: ["profiles", "presets", "space name profiles"]
                ),
                SettingsSubsection(
                    id: "behavior.spacePins",
                    title: "Space Pins",
                    keywords: ["pin", "app", "space", "rule", "yabai"]
                ),
                SettingsSubsection(
                    id: "behavior.spaceTemplates",
                    title: "Space Templates",
                    keywords: ["template", "layout", "pins", "hotkey"]
                ),
            ]
        case .hud:
            return [
                SettingsSubsection(
                    id: "appearance.hud",
                    title: "HUD Glass",
                    keywords: ["glass", "style", "clear", "regular", "tinted", "opacity", "tint strength", "finish", "corner radius", "background", "theme", "light", "dark"]
                ),
                SettingsSubsection(
                    id: "appearance.spaces",
                    title: "Cell Style",
                    keywords: ["cells", "space cells", "glass", "tint", "opacity", "corner radius", "cell appearance"]
                ),
                SettingsSubsection(
                    id: "appearance.themeEditor",
                    title: "Theme",
                    keywords: ["theme", "colour", "color", "hex", "editor"]
                ),
                SettingsSubsection(
                    id: "behavior.hud",
                    title: "Position",
                    keywords: ["position", "placement", "screen"]
                ),
                SettingsSubsection(
                    id: "behavior.navigation",
                    title: "Navigation",
                    keywords: ["navigation", "arrows", "numbers", "wrap", "missing spaces", "create spaces", "jump"]
                ),
                SettingsSubsection(
                    id: "behavior.windowDrop",
                    title: "Window Drop",
                    keywords: ["window", "drop", "drag", "modifier", "focus", "merge"]
                ),
                SettingsSubsection(
                    id: "behavior.hudClicks",
                    title: "Space Clicks",
                    keywords: ["click", "left click", "right click", "middle click", "destroy", "merge", "float", "fullscreen"]
                ),
                SettingsSubsection(
                    id: "behavior.gestures",
                    title: "Trackpad",
                    keywords: ["swipe", "gesture", "scroll", "modifier", "trackpad", "sensitivity"]
                ),
                SettingsSubsection(
                    id: "behavior.animations",
                    title: "Animations",
                    keywords: ["animation", "entrance", "scale", "grow", "contract", "slide", "speed", "curve"]
                ),
                SettingsSubsection(
                    id: "behavior.search",
                    title: "Search",
                    keywords: ["search", "windows", "titles", "space names", "auto-hide"]
                ),
                SettingsSubsection(
                    id: "behavior.feedback",
                    title: "Feedback",
                    keywords: ["feedback", "auto-hide", "space change", "typed numbers", "messages"]
                ),
            ]
        case .glyphStrip:
            return [
                SettingsSubsection(
                    id: "glyphStrip.general",
                    title: "General",
                    keywords: ["glyph strip", "position", "menu bar", "edge", "size", "scale", "display"]
                ),
                SettingsSubsection(
                    id: "glyphStrip.contents",
                    title: "Contents",
                    keywords: ["icons", "numbers", "names", "layout badge", "app font", "dedupe", "max icons", "separators", "add button"]
                ),
                SettingsSubsection(
                    id: "glyphStrip.appearance",
                    title: "Appearance",
                    keywords: ["glass", "theme", "clear", "regular", "tinted", "finish", "opacity", "border", "corner"]
                ),
                SettingsSubsection(
                    id: "glyphStrip.themeEditor",
                    title: "Theme",
                    keywords: ["theme", "colour", "color", "hex", "editor"]
                ),
                SettingsSubsection(
                    id: "glyphStrip.hover",
                    title: "Hover Highlight",
                    keywords: ["hover", "padding", "corner radius", "highlight"]
                ),
                SettingsSubsection(
                    id: "glyphStrip.clicks",
                    title: "Clicks",
                    keywords: ["click", "action", "destroy space", "window actions", "merge", "left click", "right click"]
                ),
            ]
        case .hotkeys:
            return [
                SettingsSubsection(
                    id: "behavior.hotkeys",
                    title: "Global Shortcuts",
                    keywords: ["hotkey", "shortcut", "pinned", "glyph strip hotkey", "new space", "delete space", "cycle layout", "move space"]
                ),
                SettingsSubsection(
                    id: "behavior.hudKeys",
                    title: "HUD",
                    keywords: ["hud keys", "keyboard", "vim", "arrow", "bindings"]
                ),
            ]
        case .advanced:
            return [
                SettingsSubsection(
                    id: "advanced.diagnostics",
                    title: "Diagnostics",
                    keywords: ["diagnostics", "health", "socket", "yabai status", "log", "extra windows", "untrusted"]
                ),
                SettingsSubsection(
                    id: "advanced.presets",
                    title: "Configuration",
                    keywords: ["preset", "config preset", "export", "import", "save"]
                ),
            ]
        }
    }
}

/// Reports section headers relative to the detail pane so the sidebar can
/// follow the scroll position. Min-y values shrink as the pane scrolls down.
struct SettingsSectionOffsetKey: PreferenceKey {
    static let defaultValue: [String: CGFloat] = [:]

    static func reduce(value: inout [String: CGFloat], nextValue: () -> [String: CGFloat]) {
        value.merge(nextValue(), uniquingKeysWith: { $1 })
    }
}

extension View {
    /// Tags a settings section for scrolling, and publishes its offset so the
    /// sidebar dropdown can highlight the section currently at the top.
    func settingsAnchor(_ id: String) -> some View {
        self
            .id(id)
            .background(
                GeometryReader { proxy in
                    Color.clear.preference(
                        key: SettingsSectionOffsetKey.self,
                        value: [id: proxy.frame(in: .named(SettingsView.detailSpace)).minY]
                    )
                }
            )
    }
}