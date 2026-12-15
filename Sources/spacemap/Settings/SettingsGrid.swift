import SwiftUI

struct SettingsGrid: View {
    @Binding var maxSpaces: Int
    @Binding var gridGrowsPastMaxSpaces: Bool
    @Binding var gridLayoutIndex: Int
    @Binding var cols: Int
    @Binding var rows: Int
    @Binding var showMode: ShowMode
    @Binding var multiMonitorHUDMode: MultiMonitorHUDMode
    @Binding var unifiedHUDVisibility: SeparateHUDVisibility
    @Binding var separateHUDVisibility: SeparateHUDVisibility
    @Binding var cellStyle: CellStyle
    @Binding var showSpaceNumbers: Bool
    @Binding var showSpaceLayout: Bool
    @Binding var showBSPLayoutBadge: Bool
    @Binding var showStackLayoutBadge: Bool
    @Binding var showFloatLayoutBadge: Bool
    @Binding var showIconStrip: Bool
    @Binding var showMultiAppIcons: Bool
    @Binding var hudIconSource: GlyphStripIconSource
    @Binding var hudIconStripSeparate: Bool
    @Binding var hudIconStripSource: GlyphStripIconSource
    @Binding var showThumbnailWallpaper: Bool

    /// Bottom-left cell bar preview: one dot per space in its real rows.
    private func shapePreview(columns: Int) -> some View {
        let columns = max(1, columns)
        let cells = max(1, maxSpaces)
        let rows = max(1, (cells + columns - 1) / columns)
        return VStack(alignment: .leading, spacing: 1) {
            ForEach(0..<rows, id: \.self) { row in
                HStack(spacing: 1) {
                    ForEach(0..<columns, id: \.self) { column in
                        let index = row * columns + column
                        RoundedRectangle(cornerRadius: 0.75)
                            .frame(width: 4, height: 4)
                            .opacity(index < cells ? 1 : 0)
                    }
                }
            }
        }
        .foregroundStyle(.secondary)
        .frame(width: 44, height: CGFloat(rows) * 4 + CGFloat(rows - 1), alignment: .leading)
    }

    private var gridLayouts: [(cols: Int, rows: Int, label: String)] {
        Self.layoutOptions(maxSpaces: maxSpaces, currentCols: cols, currentRows: rows)
    }

    var body: some View {
        Section(header: SettingsSectionHeader(title: "Grid", help: "Max Spaces sets the starting shape. Real spaces always show: each extra one adds a row.").settingsAnchor("grid")) {
            HStack(spacing: 12) {
                Text("Max Spaces")
                Spacer(minLength: 12)
                SpaceNumberField(value: $maxSpaces)
            }
            .onChange(of: maxSpaces) { _, _ in
                maxSpaces = min(max(maxSpaces, SpaceLimits.maximum.lowerBound), SpaceLimits.maximum.upperBound)
                cols = Self.bestColumns(for: maxSpaces)
                rows = Self.autoRows(maxSpaces: maxSpaces, cols: cols)
                gridLayoutIndex = findBestGridLayoutIndex()
            }
            settingsToggle(
                "Grow Past Max Spaces",
                isOn: $gridGrowsPastMaxSpaces,
                help: "On, spaces above Max Spaces add rows. Off, only the first Max Spaces are drawn."
            )

            VStack(alignment: .leading, spacing: 4) {
                ForEach(Array(gridLayouts.enumerated()), id: \.offset) { index, layout in
                    Button {
                        gridLayoutIndex = index
                        cols = layout.cols
                        rows = layout.rows
                    } label: {
                        HStack(spacing: 8) {
                            shapePreview(columns: layout.cols)
                            Text(layout.label)
                            Image(systemName: "checkmark")
                                .opacity(index == gridLayoutIndex ? 1 : 0)
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }

            GlassSegmentedPicker("Show Mode", selection: $showMode, options: [
                (title: "All Spaces", value: .all),
                (title: "Active Spaces", value: .active),
            ])

            GlassSegmentedPicker("Multi-Monitor HUD", selection: $multiMonitorHUDMode, options: [
                (title: "Unified Grid", value: .unified),
                (title: "Separate HUDs", value: .separate),
            ], help: multiMonitorHUDMode == .separate
                ? "Shows one grid on each display and keeps keyboard navigation on the focused display."
                : "Shows every space in one grid; keyboard navigation can cross displays.")

            if multiMonitorHUDMode == .unified {
                GlassSegmentedPicker("Unified Grid", selection: $unifiedHUDVisibility, options: [
                    (title: "Active Display Only", value: .active),
                    (title: "All Displays", value: .all),
                ], help: unifiedHUDVisibility == .active
                    ? "Shows the unified grid on the display containing yabai's focused space."
                    : "Shows the same unified grid on every display at once.")
            }

            if multiMonitorHUDMode == .separate {
                GlassSegmentedPicker("Separate HUDs", selection: $separateHUDVisibility, options: [
                    (title: "All Displays", value: .all),
                    (title: "Active Display Only", value: .active),
                ], help: separateHUDVisibility == .active
                    ? "Shows the HUD only on the display containing yabai's focused space."
                    : "Shows a HUD on every display at once.")
            }

            GlassSegmentedPicker("Cell Style", selection: $cellStyle, options: [
                (title: "Rectangles", value: .rects),
                (title: "Hybrid", value: .hybrid),
                (title: "Icons", value: .icons),
                (title: "Thumbnails", value: .thumbnails),
                (title: "Simple", value: .simple),
            ])
            .onChange(of: cellStyle) { _, style in
                if style == .thumbnails, SystemPermissions.needsScreenRecordingRequest() {
                    SystemPermissions.requestScreenRecordingOrOpenSettings()
                }
            }
            if cellStyle == .thumbnails {
                settingsToggle("Show Wallpaper in Thumbnails", isOn: $showThumbnailWallpaper, help: "Draws the wallpaper behind windows. Off is easier to read on busy desktops.")
            }

            Toggle(showSpaceNumbersTitle, isOn: $showSpaceNumbers)
            .controlSize(.mini)
            Toggle("Show Space Layout", isOn: $showSpaceLayout)
            .controlSize(.mini)
                .disabled(!showSpaceNumbers)
            if showSpaceLayout {
                Toggle("Show BSP Layout (b)", isOn: $showBSPLayoutBadge)
                .controlSize(.mini)
                Toggle("Show Stack Layout (s)", isOn: $showStackLayoutBadge)
                .controlSize(.mini)
                settingsToggle("Show Float Layout (f)", isOn: $showFloatLayoutBadge, help: "Which layout letters the badge draws. Hiding a letter only blanks the badge.")
            }
            Toggle("Show Icon Strip", isOn: $showIconStrip)
            .controlSize(.mini)

            if showIconStrip {
                Toggle("Show Icon Per Window", isOn: $showMultiAppIcons)
                .controlSize(.mini)
                Picker("Cell Icon Style", selection: $hudIconSource) {
                    Text("Native App Icons").tag(GlyphStripIconSource.nativeIcons)
                    Text("App Font Glyphs").tag(GlyphStripIconSource.sbarFont)
                }

                Toggle("Separate Icon Strip Style", isOn: $hudIconStripSeparate)
                .controlSize(.mini)
                if hudIconStripSeparate {
                    Picker("Icon Strip Style", selection: $hudIconStripSource) {
                        Text("Native App Icons").tag(GlyphStripIconSource.nativeIcons)
                        Text("App Font Glyphs").tag(GlyphStripIconSource.sbarFont)
                    }
                } else {
                }
            }
        }
    }

    private func findBestGridLayoutIndex() -> Int {
        Self.layoutIndex(
            maxSpaces: maxSpaces,
            currentCols: cols,
            currentRows: rows
        )
    }

    /// Rows follow the real space count, so the shape is just a column choice.
    static func autoRows(maxSpaces: Int, cols: Int) -> Int {
        let columns = max(1, cols)
        return max(1, (max(maxSpaces, 1) + columns - 1) / columns)
    }

    /// Closest shape to square, so a new space count starts balanced.
    static func bestColumns(for maxSpaces: Int) -> Int {
        guard maxSpaces > 1 else { return 1 }
        return (1...maxSpaces).min {
            abs(autoRows(maxSpaces: maxSpaces, cols: $0) - $0)
                < abs(autoRows(maxSpaces: maxSpaces, cols: $1) - $1)
        } ?? 1
    }

    static func layoutOptions(
        maxSpaces: Int,
        currentCols: Int,
        currentRows: Int
    ) -> [(cols: Int, rows: Int, label: String)] {
        guard maxSpaces > 0 else { return [] }
        let top = min(16, max(maxSpaces, currentCols))
        return (1...top).map { columns in
            let rows = autoRows(maxSpaces: maxSpaces, cols: columns)
            let fullRows = maxSpaces / columns
            let remainder = maxSpaces % columns
            let label = remainder == 0
                ? "\(columns)×\(rows)"
                : "\(columns)×\(fullRows) + \(remainder)"
            return (columns, rows, label)
        }
    }

    static func layoutIndex(maxSpaces: Int, currentCols: Int, currentRows: Int) -> Int {
        layoutOptions(
            maxSpaces: maxSpaces,
            currentCols: currentCols,
            currentRows: currentRows
        ).firstIndex(where: { $0.cols == currentCols && $0.rows == currentRows }) ?? 0
    }
}
