import SwiftUI

/// Selectable sidebar row identity. Subsections carry their anchor id, which
/// is unique across panes (asserted in tests), so an id resolves back to its
/// section without storing the section alongside.
enum SidebarID: Hashable {
    case section(SettingsView.SidebarSection)
    case subsection(String)

    /// Highlight identity for the current pane state: the scrolled-to
    /// subsection when it belongs to the selected section and that section
    /// is expanded, else the section header itself. A collapsed section
    /// renders no subsection rows, so pointing at one would lose the
    /// highlight (and VoiceOver's selected trait) entirely.
    static func selection(
        selectedSection: SettingsView.SidebarSection,
        currentSubsection: String?,
        isSelectedSectionExpanded: Bool
    ) -> SidebarID {
        if isSelectedSectionExpanded,
           let currentSubsection,
           selectedSection.subsections.contains(where: { $0.id == currentSubsection }) {
            return .subsection(currentSubsection)
        }
        return .section(selectedSection)
    }

    /// Section and subsection a selection change acts on: the first
    /// subsection for a section header, the named one for a subsection row.
    static func resolve(
        _ id: SidebarID
    ) -> (section: SettingsView.SidebarSection, subsection: SettingsSubsection)? {
        switch id {
        case .section(let section):
            guard let first = section.subsections.first else { return nil }
            return (section, first)
        case .subsection(let subsectionID):
            for section in SettingsView.SidebarSection.allCases {
                if let subsection = section.subsections.first(where: { $0.id == subsectionID }) {
                    return (section, subsection)
                }
            }
            return nil
        }
    }
}

/// Sidebar with one expandable group per pane, mirroring IINA's settings
/// sidebar. The open group follows the pane's scroll position; selecting a
/// subsection scrolls the detail pane to that section.
struct SettingsSidebar: View {
    @Binding var selectedSection: SettingsView.SidebarSection
    @Binding var currentSubsection: String?
    let onSelectSection: (SettingsView.SidebarSection) -> Void
    let onSelectSubsection: (SettingsSubsection) -> Void
    @State private var expanded: Set<SettingsView.SidebarSection> = [.spaces]
    @State private var query = ""
    @FocusState private var searchFocused: Bool

    private var isSearching: Bool {
        !query.trimmingCharacters(in: .whitespaces).isEmpty
    }

    /// Every subsection whose title or keywords match, across all panes.
    private var searchResults: [(section: SettingsView.SidebarSection, subsection: SettingsSubsection)] {
        SettingsView.SidebarSection.allCases.flatMap { section in
            section.subsections
                .filter { SettingsSearch.matches(query: query, text: $0.searchText) }
                .map { (section, $0) }
        }
    }

    /// List selection derived from pane state. The setter runs only for user
    /// selection (click or arrow keys), replaying the old row-tap closures.
    /// Detail-scroll writes to currentSubsection bypass it: they move the
    /// highlight without re-triggering a detail scroll.
    private var listSelection: Binding<SidebarID?> {
        Binding(
            get: {
                SidebarID.selection(
                    selectedSection: selectedSection,
                    currentSubsection: currentSubsection,
                    isSelectedSectionExpanded: isSearching || expanded.contains(selectedSection)
                )
            },
            set: { newValue in
                guard let newValue,
                      let resolved = SidebarID.resolve(newValue) else { return }
                selectedSection = resolved.section
                switch newValue {
                case .section:
                    onSelectSection(resolved.section)
                case .subsection:
                    onSelectSubsection(resolved.subsection)
                }
            }
        )
    }

    var body: some View {
        List(selection: listSelection) {
            if isSearching {
                if searchResults.isEmpty {
                    SearchNoResultsView(query: query, fallbackText: "No settings found")
                } else {
                    ForEach(searchResults, id: \.subsection.id) { result in
                        searchRow(result.subsection, in: result.section)
                    }
                }
            } else {
                ForEach(SettingsView.SidebarSection.allCases) { section in
                    sectionRow(section)
                    if expanded.contains(section) {
                        subsectionRows(for: section)
                    }
                }
            }
        }
        .listStyle(.sidebar)
        .searchable(text: $query, placement: .sidebar, prompt: "Search Settings")
        .searchFocusedIfAvailable($searchFocused)
        .navigationSplitViewColumnWidth(min: 220, ideal: 260, max: 320)
        .background(Color.clear)
        .onChange(of: selectedSection) { section in
            expanded = [section]
        }
        .onChange(of: currentSubsection) { id in
            guard let id,
                  let section = SettingsView.SidebarSection.allCases.first(where: {
                      $0.subsections.contains(where: { $0.id == id })
                  }) else { return }
            expanded = [section]
        }
    }

    private func subsectionRows(for section: SettingsView.SidebarSection) -> some View {
        let subsections = section.subsections
        return ForEach(Array(subsections.enumerated()), id: \.element.id) { index, subsection in
            if index == 0 || subsections[index - 1].group != subsection.group {
                Text(subsection.group.uppercased())
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(.tertiary)
                    .padding(.top, index == 0 ? 2 : 8)
            }
            subsectionRow(subsection, in: section)
        }
    }

    private func searchRow(
        _ subsection: SettingsSubsection,
        in section: SettingsView.SidebarSection
    ) -> some View {
        HStack(spacing: 8) {
            VStack(alignment: .leading, spacing: 1) {
                Text(subsection.title)
                    .font(.system(size: 13))
                Text("\(section.rawValue) · \(subsection.group)")
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
        }
        .contentShape(Rectangle())
        .listRowInsets(EdgeInsets(top: 4, leading: 8, bottom: 4, trailing: 8))
        .accessibilityLabel("\(section.rawValue), \(subsection.title)")
        .tag(SidebarID.subsection(subsection.id))
    }

    private func sectionRow(_ section: SettingsView.SidebarSection) -> some View {
        HStack(spacing: 8) {
            Image(systemName: sidebarIcon(for: section))
                .font(.system(size: 15, weight: .medium))
                .frame(width: 22)
            Text(section.rawValue)
                .font(.system(size: 15, weight: .medium))
            Spacer(minLength: 4)
            if section.subsections.count > 1 {
                // Separate from row selection: toggles expansion only, so
                // selecting the header never collapses it under the arrows.
                Button {
                    if expanded.contains(section) {
                        expanded.remove(section)
                    } else {
                        expanded.insert(section)
                    }
                } label: {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(.secondary)
                        .rotationEffect(.degrees(expanded.contains(section) ? 90 : 0))
                }
                .buttonStyle(.plain)
                .accessibilityLabel(
                    expanded.contains(section)
                        ? "Collapse \(section.rawValue)"
                        : "Expand \(section.rawValue)"
                )
            }
        }
        .contentShape(Rectangle())
        .listRowInsets(EdgeInsets(top: 5, leading: 8, bottom: 5, trailing: 8))
        .accessibilityLabel(section.rawValue)
        .tag(SidebarID.section(section))
    }

    private func subsectionRow(
        _ subsection: SettingsSubsection,
        in section: SettingsView.SidebarSection
    ) -> some View {
        HStack(spacing: 8) {
            Text(subsection.title)
                .font(.system(size: 13))
            Spacer(minLength: 0)
        }
        .padding(.leading, 30)
        .contentShape(Rectangle())
        .listRowInsets(EdgeInsets(top: 2, leading: 8, bottom: 2, trailing: 8))
        .accessibilityLabel("\(section.rawValue), \(subsection.title)")
        .tag(SidebarID.subsection(subsection.id))
    }

    private func sidebarIcon(for section: SettingsView.SidebarSection) -> String {
        switch section {
        case .general: return "gearshape"
        case .spaces: return "square.grid.2x2"
        case .hud: return "rectangle.on.rectangle"
        case .hotkeys: return "keyboard"
        case .glyphStrip: return "rectangle.split.1x2"
        case .advanced: return "wrench.and.screwdriver"
        }
    }
}