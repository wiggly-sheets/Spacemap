import SwiftUI
import Combine

/// Lightweight hover channel shared by the panel's root grid. Mutating `cell`
/// repaints only the cell borders/backgrounds that read it; no state fetch,
/// icon preload, thumbnail capture or panel resize is involved.
final class HUDHoverState: ObservableObject {
    @Published var cell: Int?
}

struct GridView: View {
    let state: GridState
    let hoveredCell: Int?
    let onSelect: (Int) -> Void
    let uiScale: Double
    @ObservedObject var numberState: HUDNumberState
    let noticeState: HUDNoticeState
    /// `nil` means animations are off.
    let hudAnimation: Animation?
    let focusedSpaceTransition: HUDSpaceTransition
    /// Captured once by the caller, so the theme and the dark variants
    /// resolve from the same appearance read.
    let isDark: Bool
    let resolvedTheme: AppTheme
    /// True when the panel's AppKit content root supplies the Liquid Glass
    /// layer, so the SwiftUI background must stay clear.
    let usesNativeGlass: Bool
    /// Drag between HUD cells: report the source space and the screen point at
    /// release. Nil in tests and previews.
    let onSpaceDrop: ((Int, NSPoint) -> Void)?
    let onWindowDrop: (([Int], Int, NSPoint) -> Void)?
    let onDragActive: ((Bool) -> Void)?
    let onSpaceDragStart: ((Int) -> Void)?
    let onWindowDragStart: ((Int) -> Void)?
    @ObservedObject private var hoverState: HUDHoverState
    private let usesHoverState: Bool
    

    private let _visibleSpaceIndices: [Int]
    private let activeSpaceIndices: Set<Int>
    private let labelBySpaceIndex: [Int: String]
    private let typeBySpaceIndex: [Int: String]
    private let nameBySpaceIndex: [Int: String]
    private let displayIndexBySpace: [Int: Int]
    private let boundsByDisplayIndex: [Int: CGRect]

    private struct DisplayBoundary: Identifiable {
        let offset: Int
        let displayIndex: Int

        var id: Int { offset }
    }
    
    var body: some View {
        let cells = visibleSpaceIndices
        let safeCols = max(1, state.config.cols)
        let rows = stride(from: 0, to: cells.count, by: safeCols).map {
            Array(cells[$0..<min($0 + safeCols, cells.count)])
        }
        VStack(spacing: effectiveGap) {
            ForEach(0..<rows.count, id: \.self) { row in
                HStack(spacing: effectiveGap) {
                    ForEach(rows[row], id: \.self) { spaceIndex in
                        makeCell(for: spaceIndex, row: row)
                    }
                }
            }
        }
        .padding(effectivePadding)
        .background(
            HUDBackground(style: state.config.backgroundStyle,
                          glassStyle: state.config.glassStyle,
                          cornerRadius: CGFloat(state.config.hudCornerRadius),
                          alpha: state.config.effectiveBackgroundOpacity(for: state.config.backgroundStyle),
                          isDarkMode: isDark,
                          themeColor: Color(hex: AppTheme.adaptedSolidHex(resolvedTheme.background, isDark: isDark)),
                          tintColor: Color(hex: resolvedTheme.focused)
                              .opacity(Double(state.config.glassTintStrength.alpha)),
                          glassTintedMaterial: state.config.glassTintedMaterial,
                          usesNativeGlass: usesNativeGlass)
        )
        .overlay(alignment: .topLeading) {
            displayBoundaryOverlay
        }
        .overlay(alignment: .topLeading) {
            focusedSlideOverlay
        }
        .overlay {
            HUDNumberOverlay(state: numberState, theme: resolvedTheme, fontName: state.config.hudFontName, overrideColor: hudTextOverride)
        }
        .overlay(alignment: .bottom) {
            HUDNoticeOverlay(state: noticeState, theme: resolvedTheme, fontName: state.config.hudFontName, overrideColor: hudTextOverride)
                .padding(.bottom, effectivePadding)
        }
        // Slide uses the same curve for cell focus colours as for the moving ring.
        .animation(focusedSpaceTransition == .none ? nil : hudAnimation, value: state.focusedIndex)
        .animation(hudAnimation, value: state.spaces.count)
    }
    
    private func spaceLabel(for index: Int) -> String? {
        labelBySpaceIndex[index]
    }
    
    var visibleSpaceIndices: [Int] {
        _visibleSpaceIndices
    }

    /// Current drop-target cell. A shared `HUDHoverState` supersedes the
    /// value snapshot passed at render time, so mutating it repaints the
    /// affected cell without rebuilding the grid.
    var dropTargetSpaceIndex: Int? {
        usesHoverState ? hoverState.cell : hoveredCell
    }

    private var displayBoundaries: [DisplayBoundary] {
        guard state.config.multiMonitorHUDMode == .unified,
              state.populatedDisplayIndices.count > 1 else { return [] }

        var boundaries: [DisplayBoundary] = []
        var previousDisplayIndex: Int?
        for (offset, spaceIndex) in visibleSpaceIndices.enumerated() {
            guard let displayIndex = displayIndexBySpace[spaceIndex] else { continue }
            if let previousDisplayIndex, previousDisplayIndex != displayIndex {
                boundaries.append(DisplayBoundary(offset: offset, displayIndex: displayIndex))
            }
            previousDisplayIndex = displayIndex
        }
        return boundaries
    }

    @ViewBuilder
    private var displayBoundaryOverlay: some View {
        GeometryReader { _ in
            ForEach(displayBoundaries) { boundary in
                let columns = max(1, state.config.cols)
                let row = boundary.offset / columns
                let column = boundary.offset % columns
                let slotWidth = effectiveCellWidth + effectiveGap
                let slotHeight = effectiveCellHeight + effectiveGap
                let separatorColor = Color(hex: resolvedTheme.focused).opacity(isDark ? 0.7 : 0.45)

                if column == 0 {
                    Rectangle()
                        .fill(separatorColor)
                        .frame(width: idealSize.width - effectivePadding * 2, height: max(2, effectiveGap * 0.2))
                        .offset(
                            x: effectivePadding,
                            y: effectivePadding + CGFloat(row) * slotHeight - effectiveGap / 2
                        )
                } else {
                    Rectangle()
                        .fill(separatorColor)
                        .frame(width: max(2, effectiveGap * 0.2), height: effectiveCellHeight + effectiveGap)
                        .offset(
                            x: effectivePadding + CGFloat(column) * slotWidth - effectiveGap / 2,
                            y: effectivePadding + CGFloat(row) * slotHeight - effectiveGap / 2
                        )
                }
            }
        }
        .allowsHitTesting(false)
    }
    
    @ViewBuilder
    private var focusedSlideOverlay: some View {
        if focusedSpaceTransition == .slide,
           let focusedIndex = state.focusedIndex,
           let position = visibleSpaceIndices.firstIndex(of: focusedIndex) {
            let columns = max(1, state.config.cols)
            let row = position / columns
            let column = position % columns
            let slotWidth = effectiveCellWidth + effectiveGap
            let slotHeight = effectiveCellHeight + effectiveGap
            RoundedRectangle(cornerRadius: cellCornerRadius)
                .strokeBorder(Color(hex: resolvedTheme.focused), lineWidth: CellView.CellBorder.emphasized)
                .frame(width: effectiveCellWidth, height: effectiveCellHeight)
                .offset(
                    x: effectivePadding + CGFloat(column) * slotWidth,
                    y: effectivePadding + CGFloat(row) * slotHeight
                )
                .animation(hudAnimation, value: state.focusedIndex)
                .allowsHitTesting(false)
        }
    }

    private func makeCell(for spaceIndex: Int, row: Int) -> some View {
        let cellSpaceIndex = spaceIndex
        let cellSpaceLabel = spaceLabel(for: spaceIndex)
        let cellSpaceName = nameBySpaceIndex[spaceIndex]
        let cellIsFocused = spaceIndex == state.focusedIndex
        let cellIsDropTarget = dropTargetSpaceIndex == spaceIndex
        let cellWindows = state.windows(forSpace: spaceIndex)
        let cellDisplayBounds = displayIndexBySpace[spaceIndex].flatMap { boundsByDisplayIndex[$0] } ?? state.displayBounds
        let cellStyle = state.config.cellStyle
        let cellIsActive = activeSpaceIndices.contains(spaceIndex)
        let cellIsSearchDimmed = numberState.matchingSpaces.map { !$0.contains(spaceIndex) } ?? false

        return CellView(
            spaceIndex: cellSpaceIndex,
            spaceLabel: cellSpaceLabel,
            spaceName: cellSpaceName,
            spaceLayoutBadge: typeBySpaceIndex[spaceIndex].map {
                CellView.spaceLayoutBadge(
                    for: $0,
                    showBSP: state.config.showBSPLayoutBadge,
                    showStack: state.config.showStackLayoutBadge,
                    showFloat: state.config.showFloatLayoutBadge
                )
            } ?? "",
            isFocused: cellIsFocused,
            drawsFocusBorder: focusedSpaceTransition != .slide,
            isDropTarget: cellIsDropTarget,
            isActive: cellIsActive,
            isSearchDimmed: cellIsSearchDimmed,
            spaceExists: activeSpaceIndices.contains(spaceIndex),
            windows: cellWindows,
            displayBounds: cellDisplayBounds,
            cellStyle: cellStyle,
            spaceBackground: spaceBackground,
            spaceCornerRadius: CGFloat(state.config.spacesCornerRadius),
            onSelect: onSelect,
            uiScale: GridLayout.effectiveScale(for: uiScale),
            resolvedTheme: resolvedTheme,
            isDarkMode: isDark,
            iconScale: 0.2 + CGFloat(state.config.iconScale) * 0.8,
            showSpaceNumbers: state.config.showSpaceNumbers,
            showSpaceLayout: state.config.showSpaceLayout,
            showSpaceNames: state.config.showSpaceNames,
            showIconStrip: state.config.showIconStrip,
            showMultiAppIcons: state.config.showMultiAppIcons,
            showExtraWindows: state.config.showExtraWindows,
            iconSource: state.config.hudIconSource,
            stripIconSource: state.config.resolvedHUDIconStripSource,
            hudFontName: state.config.hudFontName,
            hudFontSize: state.config.hudFontSize,
            hudTextColor: state.config.hudTextColor,
            onDragActive: onDragActive,
            onDragEnd: onSpaceDrop.map { drop in { point in drop(spaceIndex, point) } },
            onSpaceDragStart: onSpaceDragStart,
            onWindowDragStart: onWindowDragStart,
            onWindowDrop: onWindowDrop.map { drop in { ids, source, point in drop(ids, source, point) } }
        )
        .scaleEffect(cellIsDropTarget ? 1.04 : 1)
        .animation(hudAnimation, value: cellIsDropTarget)
        .transition(
            .asymmetric(
                insertion: .scale(scale: 0.85).combined(with: .opacity),
                removal: .opacity
            )
        )
    }
    
    private var hudTextOverride: Color? {
        ThemeCodec.parseHexValue(state.config.hudTextColor).map { Color(hex: $0) }
    }

    private var spaceBackground: CellSpaceBackground {
        CellSpaceBackground.from(config: state.config, resolvedTheme: resolvedTheme, isDark: isDark)
    }

    private var cellCornerRadius: CGFloat {
        spaceBackground == .theme ? 4 : CGFloat(state.config.spacesCornerRadius)
    }

    private var effectiveScale: CGFloat { GridLayout.effectiveScale(for: uiScale) }
    var effectiveCellWidth: CGFloat { GridLayout.cellSize(for: uiScale).width }
    var effectiveCellHeight: CGFloat { GridLayout.cellSize(for: uiScale).height }
    var effectiveGap: CGFloat { GridLayout.gap(for: uiScale) }
    var effectivePadding: CGFloat { GridLayout.padding(for: uiScale) }

    var idealSize: CGSize {
        GridLayout.idealSize(visibleIndices: visibleSpaceIndices.count,
                             cols: state.config.cols,
                             uiScale: uiScale)
    }

    init(
        state: GridState,
        hoveredCell: Int?,
        hoverState: HUDHoverState? = nil,
        numberState: HUDNumberState = HUDNumberState(),
        noticeState: HUDNoticeState = HUDNoticeState(),
        onSelect: @escaping (Int) -> Void,
        uiScale: Double = 1.0,
        isDark: Bool = false,
        resolvedTheme: AppTheme,
        spaceIndices: [Int]? = nil,
        usesNativeGlass: Bool = false,
        hudAnimation: Animation? = .easeInOut(duration: 0.32),
        focusedSpaceTransition: HUDSpaceTransition = .fade,
        onSpaceDrop: ((Int, NSPoint) -> Void)? = nil,
        onWindowDrop: (([Int], Int, NSPoint) -> Void)? = nil,
        onDragActive: ((Bool) -> Void)? = nil,
        onSpaceDragStart: ((Int) -> Void)? = nil,
        onWindowDragStart: ((Int) -> Void)? = nil
    ) {
        self.state = state
        self.hoveredCell = hoveredCell
        self._numberState = ObservedObject(wrappedValue: numberState)
        self.noticeState = noticeState
        self.hudAnimation = hudAnimation
        self.focusedSpaceTransition = focusedSpaceTransition
        self.usesNativeGlass = usesNativeGlass
        self.onSpaceDrop = onSpaceDrop
        self.onWindowDrop = onWindowDrop
        self.onDragActive = onDragActive
        self.onSpaceDragStart = onSpaceDragStart
        self.onWindowDragStart = onWindowDragStart
        self.onSelect = onSelect
        self.uiScale = uiScale
        self.isDark = isDark
        self.resolvedTheme = resolvedTheme
        self.usesHoverState = hoverState != nil
        self._hoverState = ObservedObject(wrappedValue: hoverState ?? HUDHoverState())
        if let spaceIndices {
            self._visibleSpaceIndices = spaceIndices.sorted()
        } else {
            let activeSet = Set(state.spaces.map { $0.index })
            self._visibleSpaceIndices = GridLayout.visibleSpaceIndices(
                maxSpaces: state.config.maxSpaces,
                showMode: state.config.showMode,
                activeIndices: activeSet,
                growsPastMaxSpaces: state.config.gridGrowsPastMaxSpaces
            )
        }
        self.activeSpaceIndices = Set(state.spaces.map(\.index))
        self.labelBySpaceIndex = Dictionary(
            uniqueKeysWithValues: state.spaces.compactMap { space in
                space.label.map { (space.index, $0) }
            }
        )
        self.typeBySpaceIndex = Dictionary(
            uniqueKeysWithValues: state.spaces.compactMap { space in
                space.type.map { (space.index, $0) }
            }
        )
        self.nameBySpaceIndex = state.resolvedSpaceNames
        self.displayIndexBySpace = Dictionary(
            uniqueKeysWithValues: state.spaces.map { ($0.index, $0.display) }
        )
        self.boundsByDisplayIndex = Dictionary(
            uniqueKeysWithValues: state.displays.map { ($0.index, $0.frame.cgFrame) }
        )
    }
}
