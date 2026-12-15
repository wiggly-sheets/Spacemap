import SwiftUI
import Foundation
import AppKit

struct SettingsAppearanceView: View {
    @Binding var theme: String
    @Binding var themeLight: String
    @Binding var themeDark: String
    @Binding var mode: ThemeMode
    @Binding var backgroundAlpha: Double
    @Binding var backgroundStyle: HUDBackgroundStyle
    @Binding var glassStyle: HUDGlassStyle
    @Binding var glassClearVariant: Int
    @Binding var glassRegularVariant: Int
    @Binding var glassTintedVariant: Int
    @Binding var glassTintedStrength: HUDTintStrength
    @Binding var glassClearOpacity: Double
    @Binding var glassRegularOpacity: Double
    @Binding var glassTintedOpacity: Double
    @Binding var solidOpacity: Double
    @Binding var matchBackgroundOpacity: Bool
    @Binding var hudShadow: Bool
    @Binding var hudCornerRadius: Double
    @Binding var hudFontName: String
    @Binding var hudFontSize: Double
    @Binding var hudTextColor: String
    @Binding var iconScale: Double
    @Binding var uiScale: Double
    @Binding var spacesMatchBackground: Bool
    @Binding var spacesBackgroundStyle: SpacesBackgroundStyle
    @Binding var spacesGlassStyle: HUDGlassStyle
    @Binding var spacesGlassClearVariant: Int
    @Binding var spacesGlassRegularVariant: Int
    @Binding var spacesGlassTintedVariant: Int
    @Binding var spacesGlassTintStrength: HUDTintStrength
    @Binding var spacesOpacity: Double
    @Binding var spacesCornerRadius: Double

    /// The typed hex is kept here until it parses, so a half-typed "#12" is
    /// never written to the config.
    @State private var hudTextColorText = ""
    /// Which theme slot the library and the editor act on, frozen when the
    /// pane appears. A later mode or system appearance switch must not
    /// retarget them: the editor reloads on change and would drop unsaved
    /// colours. The caption above the library says which slot is frozen.
    @State private var themeTargetIsDarkSlot: Bool?
    let themeStore: ThemeStore
    let themeCatalog: ThemeCatalogService

    var body: some View {
        Section(header: SettingsSectionHeader(title: "HUD Glass", help: "Clear is the native light material, Regular frosted, Tinted adds the theme accent.\nFinish picks a named look; results vary by OS and wallpaper. Tint Strength sets how strongly the accent shows.\nRounds the outside edge of the whole HUD panel. Space cells keep their own shape.\nNative font panel. The size is the number base; HUD scale applies to names, badges and feedback too.\nOverrides HUD text colour. Empty follows the theme. Useful when numbers are hard to read.\nAuto switches the Light and Dark themes with the system appearance. Leaving both on Use Theme pins the Theme above in every mode. Theme is the fallback when a slot is empty. The Appearance mode pins its slot: Light uses Light Theme, Dark uses Dark Theme.").settingsAnchor("appearance.hud")) {
            Picker("Theme", selection: $theme) {
                ForEach(themeStore.allNames(), id: \.self) { name in
                    Text(name.capitalized).tag(name)
                }
            }

            Picker("Light Theme", selection: $themeLight) {
                Text("Use Theme").tag("")
                ForEach(themeStore.allNames(), id: \.self) { name in
                    Text(name.capitalized).tag(name)
                }
            }

            Picker("Dark Theme", selection: $themeDark) {
                Text("Use Theme").tag("")
                ForEach(themeStore.allNames(), id: \.self) { name in
                    Text(name.capitalized).tag(name)
                }
            }

            Text(targetsDarkThemeSlot
                ? "Theme Library and editor target the Dark Theme."
                : "Theme Library and editor target the Light Theme.")
                .font(.caption)
                .foregroundStyle(.secondary)

            HStack {
                Button("Browse Themes…") {
                    ThemeLibraryWindowController.shared.show(currentTheme: activeThemeName, catalog: themeCatalog) { name in
                        activeThemeSlot.wrappedValue = name
                    }
                }
                .liquidGlassButtonStyle()
                Button("Open Config File") {
                    let url = URL(fileURLWithPath: ConfigStore().configPath)
                    _ = NSWorkspace.shared.open(url)
                }
                .liquidGlassButtonStyle()
                Button("Open Themes Folder") {
                    _ = NSWorkspace.shared.open(themeStore.directory)
                }
                .liquidGlassButtonStyle()
            }

            GlassSegmentedPicker("Appearance", selection: $mode, options: [
                (title: "Light", value: .light),
                (title: "Dark", value: .dark),
                (title: "Auto", value: .auto),
            ])

            GlassSegmentedPicker("Background Style", selection: $backgroundStyle, options: [
                (title: "Glass", value: .glass),
                (title: "Solid", value: .solid),
            ])

            if backgroundStyle == .glass {
                GlassSegmentedPicker("Glass Style", selection: $glassStyle, options: [
                    (title: "Clear", value: .clear),
                    (title: "Regular", value: .regular),
                    (title: "Tinted", value: .tinted),
                ])
                variantPicker("Glass Finish", selection: glassVariantBinding, style: glassStyle)
                if glassStyle == .tinted {
                    GlassSegmentedPicker("Tint Strength", selection: $glassTintedStrength, options: [
                        (title: "Light", value: .light),
                        (title: "Medium", value: .medium),
                        (title: "Full", value: .full),
                    ])
                }
            }

            settingsToggle(
                "Use Same Opacity for All Styles",
                isOn: matchOpacityBinding,
                help: matchBackgroundOpacity
                    ? "Clear, opaque, tinted, and solid all share one opacity."
                    : "Each background style keeps its own opacity."
            )
            .padding(.top, 4)
                VStack(alignment: .leading) {
                    HStack(spacing: 6) {
                        Text("Background Opacity")
                            .font(.subheadline)
                        SettingsHelpBadge(text: backgroundStyle == .solid
                            ? "Solid stays unblurred; lower opacity simply lets the desktop show through, and zero hides the fill."
                            : "Controls how much backing sits behind the glass blur. Glass keeps a minimum so it never turns into a hole.")
                    }
                    CustomStepper(steps: backgroundOpacitySteps, value: activeStyleOpacity)
                }

            Toggle("Draw HUD Shadow", isOn: $hudShadow)
            .controlSize(.mini)

            VStack(alignment: .leading) {
                Text("HUD Corner Radius")
                    .font(.subheadline)
                    .bold()
                CustomStepper(steps: Self.cornerRadiusSteps(including: hudCornerRadius), value: $hudCornerRadius)
            }

            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("HUD Font").font(.subheadline).bold()
                    Text(hudFontName.isEmpty ? "System · \(Int(hudFontSize)) pt" : "\(hudFontName) · \(Int(hudFontSize)) pt")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Button("Choose Font…") {
                    HUDFontPanel.shared.present(name: hudFontName, size: hudFontSize) { name, size in
                        hudFontName = name
                        hudFontSize = min(max(size, 8), 48)
                    }
                }
                if !hudFontName.isEmpty || hudFontSize != 12 {
                    Button("Reset") {
                        hudFontName = ""
                        hudFontSize = 12
                    }
                }
            }
            Text("The quick brown fox 0123")
                .font(HUDFont.font(name: hudFontName, size: hudFontSize, weight: .medium))

            HStack {
                Text("HUD Text Color")
                Spacer()
                TextField("#RRGGBB", text: hudTextColorTextBinding)
                    .frame(width: 96)
                    .multilineTextAlignment(.trailing)
                ColorPicker("", selection: hudTextColorBinding, supportsOpacity: false)
                    .labelsHidden()
                if !hudTextColor.isEmpty {
                    Button("Theme") {
                        hudTextColor = ""
                    }
                }
            }
            .onAppear { hudTextColorText = hudTextColor }
            .onChange(of: hudTextColor) { _, value in
                // The picker, the Theme button, and a reload all land here.
                if value != hudTextColorText { hudTextColorText = value }
            }

            VStack(alignment: .leading) {
                Text("Icon Scale")
                    .font(.subheadline)
                    .bold()
                CustomStepper(steps: iconScaleSteps, value: $iconScale)
            }

            VStack(alignment: .leading) {
                Text("UI Scale")
                    .font(.subheadline)
                    .bold()
                CustomStepper(steps: uiScaleSteps, value: $uiScale)
            }
        }
        // First section, so the freeze runs when the pane appears: a Form
        // does not realize the editor section below the fold.
        .onAppear { themeTargetIsDarkSlot = targetsDarkThemeSlot }

        Section(header: SettingsSectionHeader(title: "HUD Spaces").settingsAnchor("appearance.spaces")) {
            settingsToggle("Match HUD Background", isOn: $spacesMatchBackground, help: "On, cells stay clear and the panel material shows. Off, cells draw their own fill.")
            if !spacesMatchBackground {
                GlassSegmentedPicker("Cell Background", selection: $spacesBackgroundStyle, options: [
                    (title: "None", value: .none),
                    (title: "Solid", value: .solid),
                    (title: "Glass", value: .glass),
                ])

                if spacesBackgroundStyle == .glass {
                    GlassSegmentedPicker("Cell Glass Style", selection: $spacesGlassStyle, options: [
                        (title: "Clear", value: .clear),
                        (title: "Regular", value: .regular),
                        (title: "Tinted", value: .tinted),
                    ])
                    variantPicker("Cell Finish", selection: spacesVariantBinding, style: spacesGlassStyle)
                    if spacesGlassStyle == .tinted {
                        GlassSegmentedPicker("Cell Tint Strength", selection: $spacesGlassTintStrength, options: [
                            (title: "Light", value: .light),
                            (title: "Medium", value: .medium),
                            (title: "Full", value: .full),
                        ])
                    }
                }

                VStack(alignment: .leading) {
                    Text("Cell Opacity")
                        .font(.subheadline)
                    CustomStepper(steps: Self.steps([0.0, 0.1, 0.25, 0.5, 0.75, 1.0], including: spacesOpacity), value: $spacesOpacity)
                }
                VStack(alignment: .leading) {
                    Text("Cell Corner Radius")
                        .font(.subheadline)
                    CustomStepper(steps: Self.steps([0, 2, 4, 6, 8, 12, 16, 24], including: spacesCornerRadius), value: $spacesCornerRadius)
                }
            }
        }

        SettingsThemeEditor(theme: editorThemeBinding, themeStore: themeStore)
    }

    private func variantPicker(
        _ label: String,
        selection: Binding<Int>,
        style: HUDGlassStyle
    ) -> some View {
        GlassFinishPicker(label: label, style: style, selection: selection)
    }

    /// Dark slot target: the frozen choice, or the live resolution before the
    /// first onAppear. Auto reads the system appearance only here.
    private var targetsDarkThemeSlot: Bool {
        if let themeTargetIsDarkSlot { return themeTargetIsDarkSlot }
        let systemDark = mode == .auto ? ThemeMode.systemAppearanceIsDark : false
        return mode.usesDark(systemDark: systemDark)
    }

    /// The frozen target slot, so a library pick lands where its badge showed
    /// and an editor save never moves under the user.
    private var activeThemeSlot: Binding<String> {
        targetsDarkThemeSlot ? $themeDark : $themeLight
    }


    /// The active slot theme, or the base fallback it resolves to when empty.
    private var activeThemeName: String {
        let slot = activeThemeSlot.wrappedValue
        return slot.isEmpty ? theme : slot
    }

    /// Editor reads the painted theme and saves into the active slot.
    private var editorThemeBinding: Binding<String> {
        Binding(
            get: { activeThemeName },
            set: { activeThemeSlot.wrappedValue = $0 }
        )
    }

    private var glassVariantBinding: Binding<Int> {
        switch glassStyle {
        case .clear: return $glassClearVariant
        case .regular: return $glassRegularVariant
        case .tinted: return $glassTintedVariant
        }
    }

    private var spacesVariantBinding: Binding<Int> {
        switch spacesGlassStyle {
        case .clear: return $spacesGlassClearVariant
        case .regular: return $spacesGlassRegularVariant
        case .tinted: return $spacesGlassTintedVariant
        }
    }

    /// Slider target: the shared value when matching, otherwise the active
    /// style's remembered opacity.
    private var activeStyleOpacity: Binding<Double> {
        guard !matchBackgroundOpacity else { return $backgroundAlpha }
        switch backgroundStyle {
        case .solid:
            return $solidOpacity
        case .glass:
            switch glassStyle {
            case .clear: return $glassClearOpacity
            case .regular: return $glassRegularOpacity
            case .tinted: return $glassTintedOpacity
            }
        }
    }

    /// Turning matching on seeds the shared value from the visible style so
    /// the HUD does not jump.
    private var matchOpacityBinding: Binding<Bool> {
        Binding(
            get: { matchBackgroundOpacity },
            set: { newValue in
                if newValue {
                    backgroundAlpha = activeStyleOpacity.wrappedValue
                }
                matchBackgroundOpacity = newValue
            }
        )
    }

    private var backgroundOpacitySteps: [Double] {
        let steps = Self.steps(
            [0.00, 0.05, 0.12, 0.22, 0.35, 0.50, 0.65, 0.80, 0.92, 1.00],
            including: activeStyleOpacity.wrappedValue
        )
        guard backgroundStyle == .glass else { return steps }
        return steps.filter { $0 >= glassStyle.minimumOpacity }
    }

    private static func cornerRadiusSteps(including value: Double) -> [Double] {
        steps([0, 4, 8, 10, 12, 16, 20, 24, 30, 40, 50, 60], including: value)
    }

    private var uiScaleSteps: [Double] {
        Self.steps([0.0, 0.1, 0.2, 0.3, 0.4, 0.5, 0.6, 0.7, 0.8, 0.9, 1.0], including: uiScale)
    }

    private var iconScaleSteps: [Double] {
        Self.steps([0.0, 0.1, 0.2, 0.3, 0.4, 0.5, 0.6, 0.7, 0.8, 0.9, 1.0], including: iconScale)
    }

    static func steps(_ defaults: [Double], including currentValue: Double) -> [Double] {
        Array(Set(defaults + [currentValue])).sorted()
    }

    private struct CustomStepper: View {
        let steps: [Double]
        @Binding var value: Double

        var body: some View {
            HStack {
                Button(action: { stepDown() }) {
                    Image(systemName: "minus.circle")
                }
                .disabled(currentIndex == 0)
                .help("Decrease")
                .accessibilityLabel("Decrease")
                .liquidGlassButtonStyle()

                Slider(value: Binding(
                    get: { Double(currentIndex) },
                    set: { newIndex in
                        let idx = max(0, min(steps.count - 1, Int(newIndex.rounded())))
                        value = steps[idx]
                    }
                ), in: 0...Double(steps.count - 1), step: 1)

                Button(action: { stepUp() }) {
                    Image(systemName: "plus.circle")
                }
                .disabled(currentIndex == steps.count - 1)
                .help("Increase")
                .accessibilityLabel("Increase")
                .liquidGlassButtonStyle()
            }
        }

        private var currentIndex: Int {
            if let idx = steps.firstIndex(of: value) { return idx }
            var closest = 0
            for i in 1..<steps.count {
                if abs(steps[i] - value) < abs(steps[closest] - value) { closest = i }
            }
            return closest
        }

        private func stepDown() {
            if currentIndex > 0 {
                value = steps[currentIndex - 1]
            }
        }

        private func stepUp() {
            if currentIndex < steps.count - 1 {
                value = steps[currentIndex + 1]
            }
        }
    }

    private var hudTextColorTextBinding: Binding<String> {
        Binding(
            get: { hudTextColorText },
            set: { text in
                hudTextColorText = text
                if text.isEmpty || ThemeCodec.parseHexValue(text) != nil {
                    hudTextColor = text
                }
            }
        )
    }

    private var hudTextColorBinding: Binding<Color> {
        Binding(
            get: {
                guard let value = ThemeCodec.parseHexValue(hudTextColor) else { return .white }
                return Color(.sRGB,
                             red: Double((value >> 16) & 0xff) / 255,
                             green: Double((value >> 8) & 0xff) / 255,
                             blue: Double(value & 0xff) / 255)
            },
            set: { color in
                let ns = NSColor(color).usingColorSpace(.sRGB) ?? .white
                let red = UInt32((ns.redComponent * 255).rounded())
                let green = UInt32((ns.greenComponent * 255).rounded())
                let blue = UInt32((ns.blueComponent * 255).rounded())
                hudTextColor = ThemeCodec.hex((red << 16) | (green << 8) | blue)
            }
        )
    }
}
