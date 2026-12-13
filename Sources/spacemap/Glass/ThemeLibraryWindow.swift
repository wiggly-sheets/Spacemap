import SwiftUI
import AppKit

/// Floating browser for bundled and downloadable themes.
final class ThemeLibraryWindowController: NSWindowController, NSWindowDelegate {
    static let shared = ThemeLibraryWindowController()

    private var onApply: ((String) -> Void)?
    private var currentTheme = ""

    private init() {
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 820, height: 600),
            styleMask: [.titled, .closable, .resizable, .miniaturizable],
            backing: .buffered,
            defer: false
        )
        window.title = "Theme Library"
        window.level = .floating
        window.isReleasedWhenClosed = false
        window.collectionBehavior = [.fullScreenAuxiliary]
        window.minSize = NSSize(width: 640, height: 440)
        super.init(window: window)
        window.delegate = self
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func show(
        currentTheme: String,
        catalog: ThemeCatalogService,
        onApply: @escaping (String) -> Void
    ) {
        self.onApply = onApply
        self.currentTheme = currentTheme
        guard let window else { return }
        window.contentView = NSHostingView(rootView: ThemeLibraryView(
            currentTheme: currentTheme,
            catalog: catalog
        ) { [weak self] name in
            self?.currentTheme = name
            self?.onApply?(name)
        })
        if !window.setFrameUsingName("Theme Library") {
            window.center()
        }
        window.setFrameAutosaveName("Theme Library")
        // The catalog opens calm: the search field must not start focused.
        window.initialFirstResponder = nil
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }
}

private struct ThemeLibraryView: View {
    @ObservedObject private var catalog: ThemeCatalogService
    @State private var search = ""
    @FocusState private var searchFocused: Bool
    @State private var showInstalledOnly = false
    @State private var busy: String?
    @State private var errorMessage: String?

    @State private var currentTheme: String
    let onApply: (String) -> Void

    init(
        currentTheme: String,
        catalog: ThemeCatalogService,
        onApply: @escaping (String) -> Void
    ) {
        _currentTheme = State(initialValue: currentTheme)
        _catalog = ObservedObject(wrappedValue: catalog)
        self.onApply = onApply
    }

    private enum Filter: String, CaseIterable, Identifiable {
        case all = "All", installed = "Installed", available = "Available"
        var id: String { rawValue }
    }
    @State private var filter: Filter = .all

    private var visible: [ThemeCatalogEntry] {
        catalog.entries.filter { entry in
            let installed = catalog.isInstalled(entry)
            guard filter != .installed || installed else { return false }
            guard filter != .available || !installed else { return false }
            let query = search.trimmingCharacters(in: .whitespaces)
            return query.isEmpty || entry.name.localizedCaseInsensitiveContains(query)
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            // Cmd-F focuses search. The shortcut rides a hidden button:
            // the action-bearing keyboardShortcut overload is not offered
            // to a plain container view in this SDK.
            Button("") { searchFocused = true }
                .keyboardShortcut("f", modifiers: .command)
                .focusable(false)
                .frame(width: 0, height: 0)
                .opacity(0)
                .accessibilityHidden(true)
            HStack(spacing: 12) {
                Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
                TextField("Search themes", text: $search)
                    .textFieldStyle(.plain)
                    .focused($searchFocused)
                    .onExitCommand {
                        search = ""
                        searchFocused = false
                    }
                Picker("", selection: $filter) {
                    ForEach(Filter.allCases) { Text($0.rawValue).tag($0) }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .frame(width: 260)
                Button {
                    Task { await catalog.refresh(manual: true) }
                } label: {
                    Image(systemName: "arrow.clockwise")
                }
                .help("Refresh theme catalog")
                .accessibilityLabel("Refresh theme catalog")
                .disabled(catalog.isLoading)
            }
            .padding(16)

            Divider()

            if visible.isEmpty {
                emptyState
            } else {
                ScrollView {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 220), spacing: 16)], spacing: 16) {
                        ForEach(visible) { entry in
                            card(entry)
                        }
                    }
                    .padding(16)
                }
            }

            if let message = errorMessage ?? catalog.lastError {
                Divider()
                Text(message)
                    .font(.caption)
                    .foregroundStyle(.red)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
            }
        }
        .frame(minWidth: 640, minHeight: 440)
        .task { catalog.start() }
    }

    @ViewBuilder
    private var emptyState: some View {
        if catalog.isLoading && catalog.entries.isEmpty {
            VStack(spacing: 12) {
                ProgressView()
                Text("Loading theme catalog")
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else if !search.trimmingCharacters(in: .whitespaces).isEmpty {
            SearchNoResultsView(query: search)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            ContentUnavailableView("No Themes", systemImage: "paintpalette")
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    private func card(_ entry: ThemeCatalogEntry) -> some View {
        let theme = entry.theme ?? .default
        let installed = catalog.isInstalled(entry)
        let bundled = catalog.isBundled(entry)
        let content = VStack(alignment: .leading, spacing: 12) {
            preview(theme)
                .frame(height: 80)
                .clipShape(RoundedRectangle(cornerRadius: 4))
            HStack {
                Text(entry.name)
                    .font(.headline)
                    .lineLimit(1)
                    .help(entry.name)
                Spacer()
                if bundled {
                    Text("Bundled").font(.caption2).foregroundStyle(.secondary)
                } else if installed {
                    Text("Installed").font(.caption2).foregroundStyle(.secondary)
                }
            }
            HStack(spacing: 8) {
                let applied = ThemeStore.normalizedName(currentTheme)
                    == ThemeStore.normalizedName(entry.fileStem)
                Button(applied ? "Applied" : (installed ? "Apply" : "Install")) {
                    Task { await installOrApply(entry) }
                }
                .buttonStyle(.borderedProminent)
                .disabled(busy == entry.id || applied)

                if installed && !bundled {
                    Button("Remove") { remove(entry) }
                        .buttonStyle(.bordered)
                        .disabled(busy == entry.id)
                }
                Spacer()
            }
        }
        .padding(12)
        .background(Color(nsColor: .controlBackgroundColor), in: RoundedRectangle(cornerRadius: 16))
        .contextMenu {
            let applied = ThemeStore.normalizedName(currentTheme)
                == ThemeStore.normalizedName(entry.fileStem)
            Button(applied ? "Applied" : (installed ? "Apply" : "Install")) {
                Task { await installOrApply(entry) }
            }
            .disabled(busy == entry.id || applied)
            if installed && !bundled {
                Button("Remove", role: .destructive) { remove(entry) }
                    .disabled(busy == entry.id)
            }
        }
        // Drag out as the real .toml file, when one backs this entry.
        // Item-provider drag-out rides onDrag; SwiftUI's draggable is
        // Transferable-based and would wrap the provider instead.
        if let url = catalog.themeFile(for: entry) {
            return AnyView(content.onDrag {
                NSItemProvider(contentsOf: url) ?? NSItemProvider()
            })
        }
        return AnyView(content)
    }

    private func preview(_ theme: AppTheme) -> some View {
        ZStack {
            Color(hex: theme.background)
            HStack(spacing: 6) {
                swatch(theme.rect1, 26)
                swatch(theme.rect2, 26)
                swatch(theme.rect3, 26)
            }
            .padding(.leading, 8)
            VStack(spacing: 4) {
                RoundedRectangle(cornerRadius: 3)
                    .fill(Color(hex: theme.cellBgFocused))
                    .frame(height: 14)
                RoundedRectangle(cornerRadius: 3)
                    .fill(Color(hex: theme.cellBg))
                    .frame(height: 14)
                RoundedRectangle(cornerRadius: 3)
                    .fill(Color(hex: theme.focused))
                    .frame(height: 6)
            }
            .padding(.leading, 110)
            .padding(.trailing, 10)
        }
    }

    private func swatch(_ value: UInt32, _ size: CGFloat) -> some View {
        RoundedRectangle(cornerRadius: 4)
            .fill(Color(hex: value))
            .frame(width: size, height: size)
    }

    private func installOrApply(_ entry: ThemeCatalogEntry) async {
        if catalog.isInstalled(entry) {
            currentTheme = entry.fileStem
            onApply(entry.fileStem)
            return
        }
        busy = entry.id
        errorMessage = nil
        do {
            let installed = try await catalog.install(entry)
            currentTheme = installed
            onApply(installed)
        } catch {
            errorMessage = error.localizedDescription
        }
        busy = nil
    }

    private func remove(_ entry: ThemeCatalogEntry) {
        busy = entry.id
        errorMessage = nil
        do {
            try catalog.uninstall(entry)
        } catch {
            errorMessage = error.localizedDescription
        }
        busy = nil
    }
}
