import SwiftUI
import Foundation
import CoreGraphics
import AppKit

/// Settings pane for the always-visible menu-bar glyph strip.
///
/// One `@Binding` to the whole `GlyphStripConfig`; every control writes through
/// the draft's debounced save.
struct SettingsGlyphStrip: View {

    @Binding var glyphStrip: GlyphStripConfig
    /// Name of the theme selected in the Appearance pane. The strip's palette
    /// resolves against it when the strip follows the main HUD.
    let themeName: String

    /// The app-wide store; reloaded when the pane opens so `.smthemes` edits
    /// show up without rebuilding the view.
    let themeStore: ThemeStore

    /// The strip's own theme, or the main HUD's when it follows it or matches
    /// the whole HUD appearance.
    private var effectiveThemeName: String {
        themeStore.resolvedThemeName(strip: glyphStrip, hudTheme: themeName)
    }

    var body: some View {
        Section(header: SettingsSectionHeader(title: "Glyph Strip", help: "To show the strip as a compact menu-bar item, use General > Glyph Strip Menu Bar.\nPosition is stored per display type; a no-notch screen keeps its own.\nBeside Numbers keeps one row. Under Numbers stacks icons below the number.\nOne space per row for edge strips. Drag to place; position and display are saved per screen type.").settingsAnchor("glyphStrip.general")) {
            settingsToggle("Enabled", isOn: $glyphStrip.enabled, help: "Each space shows its index plus a glyph per window.")
            settingsToggle("Hide in Fullscreen", isOn: $glyphStrip.hideInFullscreen, help: "Hides the strip while another app is in native fullscreen.")
            // A status item sits in the menu bar, where no window can cover it,
            // so both overlay checks only run for the floating strip.
            if glyphStrip.displayMode == .floating {
                settingsToggle("Hide Behind Windows", isOn: $glyphStrip.hideBehindWindows, help: "Hides the strip while another app's window covers it, such as an app that hides the menu bar to fill the screen.")
                if glyphStrip.hideBehindWindows {
                    settingsToggle("Reveal on Top Hover", isOn: $glyphStrip.revealOnTopEdge, help: "Shows the strip while the pointer rests against the top edge of the screen, the way it reveals an auto-hidden menu bar.")
                }
            }

            if glyphStrip.displayMode == .floating {
            Picker("Position on Notched Screen", selection: $glyphStrip.position) {
                Text("Left of Notch").tag(GlyphStripPosition.leftOfNotch)
                Text("Right of Notch").tag(GlyphStripPosition.rightOfNotch)
                Text("Center").tag(GlyphStripPosition.center)
                Text("Custom").tag(GlyphStripPosition.custom)
            }
            Picker("Position on Screen Without Notch", selection: $glyphStrip.plainPosition) {
                Text("Left Edge").tag(GlyphStripPosition.leftOfNotch)
                Text("Center").tag(GlyphStripPosition.center)
                Text("Right Edge").tag(GlyphStripPosition.rightOfNotch)
                Text("Custom").tag(GlyphStripPosition.custom)
            }

            if glyphStrip.position == .custom || glyphStrip.plainPosition == .custom {
                Picker("Layout", selection: $glyphStrip.orientation) {
                    Text("Horizontal").tag(GlyphStripOrientation.horizontal)
                    Text("Vertical").tag(GlyphStripOrientation.vertical)
                }
                if glyphStrip.orientation == .vertical {
                    Picker("Icon Layout", selection: $glyphStrip.verticalLayout) {
                        Text("Beside Numbers").tag(GlyphStripVerticalLayout.inline)
                        Text("Under Numbers").tag(GlyphStripVerticalLayout.stacked)
                    }
                }
                settingsToggle("Lock Position", isOn: $glyphStrip.lockPosition, help: "Locks the strip where both screen types use Custom. Off by default.")
            }

            if glyphStrip.position == .leftOfNotch || glyphStrip.position == .rightOfNotch {
                stepper("Notch Margin", value: $glyphStrip.margin, range: 0...40, step: 1, help: "Gap between the strip and the edge of the notch area.")
            }
            if glyphStrip.plainPosition == .leftOfNotch || glyphStrip.plainPosition == .rightOfNotch {
                stepper("Edge Margin", value: $glyphStrip.plainMargin, range: 0...40, step: 1, help: "Gap between the strip and the screen edge on a display without a notch.")
            }
            settingsToggle("Draw Over Menu Bar Items", isOn: $glyphStrip.drawOverMenuBarItems, help: "Paints the strip over menu bar items instead of stopping before them. Items under the strip stop responding to clicks while it is visible.")
            }

            Toggle("Same Padding on All Sides", isOn: $glyphStrip.lockPadding)
            .controlSize(.mini)
            if glyphStrip.lockPadding {
                stepper("Padding", value: $glyphStrip.padding, range: 0...40, step: 1, help: "Space between the glyphs and the strip edge, on every side.")
            } else {
                stepper("Horizontal Padding", value: $glyphStrip.horizontalPadding, range: 0...40, step: 1)
                stepper("Vertical Padding", value: $glyphStrip.verticalPadding, range: 0...40, step: 1, help: "Separate left/right and top/bottom padding.")
            }

            Section(header: SettingsSectionHeader(title: "Contents", help: "Names come from the active profile. Unnamed spaces keep their number; names are shortened past 12 characters. Names mode drops the layout suffix.\nFloating spaces are marked f, stack spaces s, bsp spaces b. Each letter can be hidden.\nApp Font draws sketchybar-app-font glyphs. Native Icons draws app icons, falling back to glyphs then initials.").settingsAnchor("glyphStrip.contents")) {
                Toggle(showSpaceNumbersTitle, isOn: $glyphStrip.showSpaceNumbers)
                .controlSize(.mini)
                if glyphStrip.showSpaceNumbers {
                    Picker("Space Labels", selection: $glyphStrip.spaceLabelStyle) {
                        Text("Numbers").tag(GlyphStripSpaceLabelStyle.numbers)
                        Text("Names").tag(GlyphStripSpaceLabelStyle.names)
                        Text("Number and Name").tag(GlyphStripSpaceLabelStyle.both)
                    }
                }
                Toggle("Show Layout Suffix (f / s / b)", isOn: $glyphStrip.showLayoutSuffix)
                .controlSize(.mini)
                if glyphStrip.showLayoutSuffix {
                    Toggle("Show BSP Layout (b)", isOn: $glyphStrip.showBSPLayoutBadge)
                    .controlSize(.mini)
                    Toggle("Show Stack Layout (s)", isOn: $glyphStrip.showStackLayoutBadge)
                    .controlSize(.mini)
                    Toggle("Show Float Layout (f)", isOn: $glyphStrip.showFloatLayoutBadge)
                    .controlSize(.mini)
                }
                Toggle("Show App Icons", isOn: $glyphStrip.showAppIcons)
                .controlSize(.mini)
                Picker("Icon Source", selection: $glyphStrip.iconSource) {
                    Text("App Font").tag(GlyphStripIconSource.sbarFont)
                    Text("Native Icons").tag(GlyphStripIconSource.nativeIcons)
                }
                settingsToggle("One Glyph Per App", isOn: $glyphStrip.dedupeAppsPerSpace, help: "When on, an app with several windows on one space shows a single glyph.")
                Toggle("Show Empty Space Placeholder", isOn: $glyphStrip.showPlaceholders)
                .controlSize(.mini)
                settingsToggle("Show Display Separators", isOn: $glyphStrip.showDisplaySeparators, help: "Draws a | between spaces that sit on different displays.")
                Toggle("Show Add Space Button", isOn: $glyphStrip.showAddSpaceButton)
                .controlSize(.mini)

                stepper("Icons Per Space (0 = unlimited)", value: $glyphStrip.maxIconsPerSpace, range: 0...16, help: "Extra windows on a space collapse into a +N indicator once this cap is reached.")
            }

            Section(header: SettingsSectionHeader(title: "Appearance", help: "Glyphs, fills and the glass edge use this theme. Follow main HUD uses the Appearance pane's theme.\nClear is the native light material, Regular frosted, Tinted adds the theme accent.\nFinish picks a named glass look. Opacity still applies on top.").settingsAnchor("glyphStrip.appearance")) {
                settingsToggle(
                    "Match HUD Appearance",
                    isOn: matchHUDBinding,
                    help: glyphStrip.matchHUDAppearance
                        ? "The strip copies the HUD's material, glass style, opacity, and theme. Position, size, shape, and contents stay its own."
                        : "The strip keeps its own complete appearance."
                )

                if !glyphStrip.matchHUDAppearance {
                    Picker("Theme", selection: $glyphStrip.theme) {
                        Text("Follow main HUD").tag("")
                        ForEach(themeStore.allNames(), id: \.self) { name in
                            Text(name.capitalized).tag(name)
                        }
                    }
                }

                stepper("Icon Size", value: $glyphStrip.iconSize, range: 6...24, step: 1)
                stepper("Space Number Size", value: $glyphStrip.indexSize, range: 6...24, step: 1)
                stepper("Icon Spacing", value: $glyphStrip.iconSpacing, range: 0...20, step: 0.5)
                stepper("Index Padding", value: $glyphStrip.indexPadding, range: 0...20, step: 0.5, help: "Icon Spacing separates icons and stacked lines. Index Padding separates a space's number from its first icon.")
                stepper("Space Padding", value: $glyphStrip.spacePadding, range: 0...20, step: 0.5, help: "Gap between one space's last glyph and the next space's first glyph.")
                stepper("Maximum Length", value: $glyphStrip.autoResizeMaxLength, range: 0...2000, step: 25, help: "Shrinks glyphs to fit this length. 0 lets the strip grow at the configured sizes.")
                settingsToggle("Highlight Current Space", isOn: $glyphStrip.highlightCurrentSpace, help: "Colours come from the \(effectiveThemeName.capitalized) theme: focused for the current space, + and hover; text elsewhere.")

                if !glyphStrip.matchHUDAppearance {
                    // A status item cannot sample the desktop without flashing,
                    // so menu-bar mode offers solid or transparent only.
                    Picker("Background Material", selection: $glyphStrip.backgroundMaterial) {
                        Text("Transparent").tag(GlyphStripBackgroundMaterial.none)
                        Text("Solid").tag(GlyphStripBackgroundMaterial.solid)
                        if glyphStrip.displayMode == .floating {
                            Text("Liquid Glass").tag(GlyphStripBackgroundMaterial.liquidGlass)
                        }
                    }
                    if glyphStrip.displayMode == .floating, glyphStrip.backgroundMaterial == .liquidGlass {
                        GlassSegmentedPicker("Glass Style", selection: $glyphStrip.glassStyle, options: [
                            (title: "Clear", value: .clear),
                            (title: "Regular", value: .regular),
                            (title: "Tinted", value: .tinted),
                        ])

                        GlassFinishPicker(
                            label: "Glass Finish",
                            style: glyphStrip.glassStyle,
                            selection: stripVariantBinding
                        )
                    }
                }

                // The radius alone describes the background shape, so it has
                // nothing to act on while the material is transparent. Matching
                // the HUD may still resolve to a drawn background.
                if glyphStrip.matchHUDAppearance || glyphStrip.backgroundMaterial != .none {
                    stepper("Background Corner Radius", value: $glyphStrip.cornerRadius, range: 0...40, step: 1, help: "Rounds the background and glass mask; half the strip height or more looks like a pill.")
                }

                settingsToggle("Outline", isOn: $glyphStrip.borderEnabled, help: "Outline around the strip, independent of the material. None follows the strip bounds.")

                if !glyphStrip.matchHUDAppearance, glyphStrip.backgroundMaterial != .none {
                    settingsToggle(
                        "Use Same Opacity for All Styles",
                        isOn: matchOpacityBinding,
                        help: glyphStrip.matchBackgroundOpacity
                            ? "Clear, opaque, tinted, and solid all share one opacity."
                            : "Each background style keeps its own opacity."
                    )
                    HStack {
                        Text("Background Opacity")
                        SettingsHelpBadge(text: glyphStrip.backgroundMaterial == .solid
                            ? "Solid stays unblurred; lower opacity simply lets the menu bar and desktop show through."
                            : "Controls how much backing sits behind the glass blur.")
                        Spacer()
                        Text("\(Int((activeBackgroundOpacity.wrappedValue * 100).rounded()))%")
                            .foregroundStyle(.secondary)
                            .monospacedDigit()
                    }
                    Slider(
                        value: Binding(
                            get: { activeBackgroundOpacity.wrappedValue * 100 },
                            set: { activeBackgroundOpacity.wrappedValue = min(max($0 / 100, 0.01), 1) }
                        ),
                        in: 1...100,
                        step: 1
                    )
                }
            }

            if !glyphStrip.matchHUDAppearance {
                SettingsThemeEditor(
                    theme: stripThemeBinding,
                    themeStore: themeStore,
                    anchor: "glyphStrip.themeEditor",
                    fields: GlyphStrip.themeColorNames
                )
            }

            Section(header: SettingsSectionHeader(title: "Hover Highlight").settingsAnchor("glyphStrip.hover")) {
                stepper("Hover Padding", value: $glyphStrip.hoverPadding, range: 0...12, step: 0.5)
                stepper("Hover Corner Radius", value: $glyphStrip.hoverCornerRadius, range: 0...20, step: 0.5, help: "The highlight is the hovered glyph box plus Hover Padding, not the menu bar height.")
            }

            Section(header: SettingsSectionHeader(title: "Clicks", help: "Destroy Space applies immediately. Window actions use the focused window; Merge moves every window of the clicked space.").settingsAnchor("glyphStrip.clicks")) {
                actionPicker("Left Click", selection: $glyphStrip.leftClickAction)
                    .onChange(of: glyphStrip.leftClickAction) { _, action in requestPreviewPermissionIfNeeded(action) }
                actionPicker("Right Click", selection: $glyphStrip.rightClickAction)
                    .onChange(of: glyphStrip.rightClickAction) { _, action in requestPreviewPermissionIfNeeded(action) }
                actionPicker("Middle Click", selection: $glyphStrip.middleClickAction)
                    .onChange(of: glyphStrip.middleClickAction) { _, action in requestPreviewPermissionIfNeeded(action) }
                actionPicker("Scroll Up", selection: $glyphStrip.scrollUpAction)
                    .onChange(of: glyphStrip.scrollUpAction) { _, action in requestPreviewPermissionIfNeeded(action) }
                actionPicker("Scroll Down", selection: $glyphStrip.scrollDownAction)
                    .onChange(of: glyphStrip.scrollDownAction) { _, action in requestPreviewPermissionIfNeeded(action) }
                HStack(spacing: 12) {
                    SettingsHelpLabel("Preview Size", help: "Scales the floating preview from half to double its usual size.")
                    Spacer(minLength: 12)
                    Slider(value: $glyphStrip.previewScale, in: 0.5...2, step: 0.1)
                        .frame(width: 140)
                    Text("\(Int((glyphStrip.previewScale * 100).rounded()))%")
                        .font(.caption)
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                        .frame(width: 38, alignment: .trailing)
                }
            }
        }
        .onAppear { themeStore.reload() }
        .onChange(of: glyphStrip.displayMode) { _, mode in
            // Menu-bar mode has no glass; keep the saved material valid for the
            // picker instead of showing a blank selection.
            if mode == .menuBarItem, glyphStrip.backgroundMaterial == .liquidGlass {
                glyphStrip.backgroundMaterial = .solid
            }
        }
    }

    /// Editor reads the painted strip theme and saves into the strip's own slot.
    private var stripThemeBinding: Binding<String> {
        Binding(
            get: { effectiveThemeName },
            set: { glyphStrip.theme = $0 }
        )
    }

    /// Preview is the only action that captures the screen.
    private func requestPreviewPermissionIfNeeded(_ action: GlyphStripAction) {
        guard action == .previewSpace, SystemPermissions.needsScreenRecordingRequest() else { return }
        SystemPermissions.requestScreenRecordingOrOpenSettings()
    }

    /// Slider target: shared when matching, otherwise the active material/style.
    private func clampedStripOpacity(_ value: Double) -> Double {
        glyphStrip.backgroundMaterial == .liquidGlass
            ? max(value, glyphStrip.glassStyle.minimumOpacity)
            : value
    }

    private var activeBackgroundOpacity: Binding<Double> {
        Binding(
            get: { glyphStrip.effectiveBackgroundOpacity(for: glyphStrip.backgroundMaterial) },
            set: { newValue in
                if glyphStrip.matchBackgroundOpacity {
                    glyphStrip.backgroundOpacity = clampedStripOpacity(newValue)
                    return
                }
                switch glyphStrip.backgroundMaterial {
                case .none:
                    break
                case .solid:
                    glyphStrip.solidOpacity = newValue
                case .liquidGlass:
                    let clamped = clampedStripOpacity(newValue)
                    switch glyphStrip.glassStyle {
                    case .clear: glyphStrip.glassClearOpacity = clamped
                    case .regular: glyphStrip.glassRegularOpacity = clamped
                    case .tinted: glyphStrip.glassTintedOpacity = clamped
                    }
                }
            }
        )
    }

    private var stripVariantBinding: Binding<Int> {
        switch glyphStrip.glassStyle {
        case .clear: return $glyphStrip.glassClearVariant
        case .regular: return $glyphStrip.glassRegularVariant
        case .tinted: return $glyphStrip.glassTintedVariant
        }
    }

    private var matchOpacityBinding: Binding<Bool> {
        Binding(
            get: { glyphStrip.matchBackgroundOpacity },
            set: { newValue in
                if newValue {
                    glyphStrip.backgroundOpacity = glyphStrip.effectiveBackgroundOpacity(
                        for: glyphStrip.backgroundMaterial
                    )
                }
                glyphStrip.matchBackgroundOpacity = newValue
            }
        )
    }

    private var matchHUDBinding: Binding<Bool> {
        Binding(
            get: { glyphStrip.matchHUDAppearance },
            set: { newValue in
                glyphStrip.matchHUDAppearance = newValue
            }
        )
    }

    private func actionPicker(_ label: String, selection: Binding<GlyphStripAction>) -> some View {
        Picker(label, selection: selection) {
            ForEach(GlyphStripAction.allCases) { action in
                Text(Self.label(for: action)).tag(action)
            }
        }
        .onChange(of: selection.wrappedValue) { _, action in
            if action == .previewSpace, SystemPermissions.needsScreenRecordingRequest() {
                SystemPermissions.requestScreenRecordingOrOpenSettings()
            }
        }
    }

    private static func label(for action: GlyphStripAction) -> String {
        switch action {
        case .none: return "None"
        case .focusSpace: return "Focus Space"
        case .destroySpace: return "Destroy Space"
        case .moveWindowHere: return "Move Focused Window Here"
        case .toggleFullscreen: return "Toggle Fullscreen"
        case .floatWindow: return "Float Window"
        case .balanceWindows: return "Balance Windows"
        case .mergeWindows: return "Merge Windows"
        case .previewSpace: return "Preview Space"
        }
    }
}
