# Spacemap Roadmap

A living list of planned features, known bugs, and future improvements for the project. Items are categorized by priority and status.

## ✅ Completed

### Core Features & CLI

- **Permissions Page**: Status, request buttons, deep links and a drag helper for Accessibility and Screen Recording
- **TOML Themes + Editor**: Load `.toml` themes and edit or clone palettes in Settings
- **HUD Feedback and Motion**: Number/action notices, previous-space return on delete, optional animations (natural, springy, fast)
- **HUD and Cell Glass**: Per-style variants, tinted material, optional per-space glass layer, configurable HUD corner radius
- **Thumbnail Wallpaper**: Optional desktop image behind captures, with off-space windows included

- **CLI Options**: `--version`, `--help`, `--config`, `--trigger`, `--space <selector>`, `--show-menu`, `--settings`
- **Settings Window**: Permanent System Settings-style sidebar with highlighted categories, separate live-save detail forms, space-name editor, and hotkey recorder
- **Launch at Login**: Toggle with state indicator and first-launch prompt
- **Move to Applications Prompt**: First-launch prompt to move app to `/Applications`
- **TOML-only Config**: Uses grouped Settings-aligned TOML at `~/.config/spacemap/config.toml`
- **Config File Self-Heal**: Auto-generates on first launch and repairs missing or invalid fields
- **Config Validation**: Validates TOML keys and values on load
- **Config Backup**: Backs up to `.bak` before any config overwrite (self-heal or first-load normalize)
- **Config Presets**: One complete config.toml per preset under `~/.config/spacemap/presets/`; create from current config, defaults, or another preset; switching saves edits into the outgoing preset first
- **Config Import/Export**: Full config file import and export from Settings > Advanced (exports leave out machine-local font state)
- **HUD Key Bindings**: Every HUD action configurable through Settings > Hotkeys and the `[hudKeys]` table; each action takes several shortcuts, empty leaves it unbound (replaces the arrow/vim/extended-key toggles)
- **CLI Extensions**: `--status`, `--print-config`, `--update`, `--update-font`; `--version` reads the app bundle through the CLI symlink
- **Parser Cleanup**: Pre-2.0 key aliases removed (`hideMenuBarIcon`, `useThemeTint`, `glassAmount`, bare `glyphStrip`, `transparent` background, direct numeric `[spaceNames]` keys, inherited per-style opacities)
- **Install Standardization**: Local installs, CLI symlink target, and move-to-Applications prompt all use `/Applications`

### HUD & Display

- **HUD Active Space Highlighting**: Live refresh timer calls `refreshState` for active space highlighting
- **HUD Pinning**: `pinnedHotkey` toggles a pinned HUD; `AUTO_HIDE_TIMEOUT=0` keeps any HUD on screen
- **HUD Dual-Layering Fix**: `show()` tears down orphaned panel; `refreshState()` guards on `isVisible`
- **Cell Opacity / Inactive Dimming**: Inactive spaces dimmed in the grid
- **Simple Cell Style**: Plain empty cells with no window rendering
- **Multi-Monitor HUD Modes**: Unified or separate HUDs, each configurable for all displays or only the focused-space display, with a startup check for macOS separate Spaces
- **HUD Font**: Native font panel picks family and size (`hudFontName`/`hudFontSize`); reset returns to the system font
- **HUD Entrance Styles**: `fade`, slide from each screen edge, `scale`, `grow`, or `contract`, timed by `hudAnimationStyle` (`natural`/`springy`/`fast`) and `hudAnimationSpeed` (`regular`/`fast`/`veryFast`/`slow`/`verySlow`). Focused-space changes use `hudSpaceTransition`: `fade` (default), `slide`, or `none`

### Space Display Options

- **Show Space Numbers Toggle**: Per-cell space number display with consistent scaled insets at every HUD size
- **Show Space Names Toggle**: Per-cell custom name display
- **Show Icon Strip Toggle**: Per-cell app icon strip at bottom
- **Presence**: Choose Dock, menu bar, both or neither; Settings and About always show a Dock icon while open
- **Menu Bar Workspace Previews**: Current, nearby, all-space, and compact dot-grid modes with live yabai layout updates
- **Reliable Menu Bar Dot Updates**: Signal registration bypasses stale launch-time yabai process checks

### Glyph Strip & Profiles

- **Free Placement**: Custom position anywhere on screen, horizontal or vertical, icons beside or under space numbers, optional position lock
- **Fullscreen Hiding**: Optional hide while the focused space has a native-fullscreen window
- **Glass Options for the Strip**: Clear/regular/tinted styles, raw variant choice and tinted material, matching the HUD

- **Menu-Bar Glyph Strip**: Theme-driven per-space index + sketchybar-app-font glyphs with notch-aware placement (`leftOfNotch`/`rightOfNotch`/`center`/`custom` drag-to-move), liquid-glass/solid/none materials, gated Settings controls, and session-only show/hide hotkey
- **Space-Name Profiles**: Named name sets with active index, Settings editor section, and menu-bar switching
- **Strip Hardening**: Full-slot hit tests with glyph-sized hover, real-index click targets, global-index order across displays, measured frame = drawn frame
- **Strip Menu-Bar Mode**: `displayMode = menuBarItem` places the strip in the menu bar, keeping contents, clicks, hover and drags
- **Strip Auto-Resize**: `autoResizeMaxLength` grows or shrinks contents toward a target width or height with an 8pt legibility floor
- **Strip Split Padding**: `lockPadding` off splits into `horizontalPadding`/`verticalPadding`; vertical padding insets horizontal strips too

### Hotkeys & Navigation

- **Hotkey Rapid-Press Fix**: `isToggling` guard in `HUDWindowController`
- **F13-F20 Hotkeys + Fn Modifier**: Extended keyboard support in the config parser
- **Grid-aware Keyboard Navigation**: Arrow keys + vim keys (hjkl) with row/column wrapping
- **HUD Keyboard Isolation**: Consumes keyboard input while visible so navigation keys do not reach other apps
- **Auto-Hide Timeout Fix**: Fixed HUD not hiding and hotkey double-trigger

### System Integration

- **CLI and Man Page Symlinks**: Automatically verifies and safely creates `/usr/local/bin/spacemap` and `/usr/local/share/man/man1/spacemap.1` at launch
- **Yabai Mandatory Check**: Prevents launch if yabai is not running; shows critical alert
- **MRU Spaces Detection**: Warns user and offers to disable macOS MRU spaces
- **Accessibility Permission Recovery**: Monitors permission and event-tap health with a real Accessibility call, releases keyboard and hotkey capture on revocation, replaces the process when a revoked tap cannot be released in place, and restores input handling after re-grant
- **Dynamic yabai Path**: Auto-detects ARM (`/opt/homebrew/bin/yabai`) or Intel (`/usr/local/bin/yabai`) via FileManager
- **Menubar Improvements**: Hotkey symbols shown, Cmd+R restart, Screen Recording permissions link
- **Command Hardening**: 10s yabai timeout (SIGTERM then SIGKILL) with async pipe drains; signal socket mode 0600 with non-blocking clients
- **Release Hardening**: Tag/version mismatch rejection, appcast Unicode validation, duplicate-version entry preservation
- **Legible Menu Bar Dot Grid**: Workspace dots expand horizontally and use more menu-bar height for readability

### Theming & Customization

- **Space Naming System**: Config-based `SPACE_NAMES=1:Name,2:Name` with settings UI editor
- **File-based Theme System**: `.toml` files in `~/.config/spacemap/themes/`; 20 bundled iTerm2 themes plus Theme Library installs, editable text files
- **Theme Library**: Floating library with color previews, search, one-click install/remove/apply; catalog fetched from the `spacemap-themes` index, cached, refreshed daily
- **Theme Editor**: Clone and edit any theme by picker or typed hex; saves a separate `(Edited)` copy so originals stay untouched; external file edits reload the list
- **Theme Bug Fix**: `dropTarget` case-insensitive matching in `.smthemes` parsing

### Window Features

- **Window Previews / Thumbnails**: ScreenCaptureKit-based all-space capture with HUD exclusion, deterministic window assignment, bounded concurrency, and atomic cache refreshes
- **Hybrid Cell Style**: Rectangle layout with a proportionally scaled app icon centered in every window rectangle
- **Icon Cell Layout**: One icon per yabai window with geometry-aware placement, including duplicate-app windows and correct split ordering
- **Show Extra Windows**: `SHOW_EXTRA_WINDOWS` toggle to display nonstandard utility/background window records
- **Conditional Focus After Window Drop**: Never, always, or only while holding a selected modifier

### Settings UI Improvements

- **Settings Normalization**: UI_SCALE and ICON_SCALE normalized to 0.0–1.0 with effective scale mapping (GridView)
- **Simplified HUD_POSITION Config**: Now writes `HUD_POSITION=custom` with separate coordinate keys
- **Custom HUD Position Memory**: Custom positions persist when switching presets; stored in `CUSTOM_HUD_X`/`CUSTOM_HUD_Y`
- **Debug/Advanced Settings Section**: Socket Health Interval moved to dedicated section
- **Backend Health Diagnostics**: Live yabai process and Spacemap signal-socket status in Debug/Advanced settings
- **Settings UI Reorganization**: Six workflow categories (General, Spaces, HUD, Glyph Strip, Hotkeys, Advanced) with expandable subsections and a permanently visible selected category
- **Native Hotkey Recorder**: Clear button plus regular, F13–F20, and media-key recording

### Distribution & Builds

- **App Icon**: Adaptive Icon Composer asset for macOS 26 with a rounded legacy `.icns` fallback
- **DMG Assets**: Gray-and-black grid background with install guidance, arrow, and Applications symlink
- **Native About Window**: Tabbed project, contributor/fork, license, and software attribution
- **Fork Identity**: `com.zm.spacemap` bundle identity and capitalized `Spacemap` executable with lowercase CLI command
- **Architecture-specific Builds**: ARM64, x86_64, universal DMGs via `create-dmg`
- **CI DMG Verification**: Release workflow mounts each DMG and verifies architecture with `lipo -archs`
- **Info.plist Version Injection**: Makefile sed replaces hardcoded 1.0.0 with VERSION file at build time
- **Homebrew Tap**: `wiggly-sheets/homebrew-tap` with an arch-conditional cask rendered from the tap's own template, following the latest stable release
- **scdoc Manual**: Generated `spacemap(1)` page bundled with the app and installed alongside the CLI
- **DMG Fix**: Arch DMGs always contain `Spacemap.app` regardless of arch

### Testing & CI/CD

- **Unit Test Suite**: 944 tests across 106 files (+ `MockYabaiService.swift`)
- **GitHub Actions CI/CD**: CI (swift test + build), Release (3 DMGs + checksums), Dependabot
- **Rendering Math Tests**: 8 unit tests for scale mapping (min/max/midpoint/monotonicity)

### Code Quality

- **Extracted Pure Functions**: `parseConfig()`, `parseThemeContent()`, `CellView.appColor()`, etc.

### Localization

- **i18n Localization**: 14 languages (en, es, de, it, fr, zh-Hans, hi, ar, pt, bn, ru, ja, ko, tr)

### Features

| Task                         | Description                                                                                                | Status  |
| ---------------------------- | ---------------------------------------------------------------------------------------------------------- | ------- |
| **Icon Caching**       | Cache app icons via`IconCache` singleton to avoid re-fetching on every render                            | ✅ Done |
| **Dynamic yabai Path** | Auto-detect yabai location (`/opt/homebrew/bin/yabai` or `/usr/local/bin/yabai`) for Intel Mac support | ✅ Done |

### Bug Fixes

| Task                                 | Description                                                         | Status               |
| ------------------------------------ | ------------------------------------------------------------------- | -------------------- |
| **Drag-and-Drop Ambiguity**    | Falls back to click proximity for multi-window apps                 | 🔄 Open              |
| **Icon Strip Flicker**         | Re-fetching icons via`NSWorkspace` causes flicker on space change | ✅ Fixed (IconCache) |
| **Hotkey Limited Key Support** | Missing support for F13-F20/media keys in config parser             | ✅ Fixed             |

## 🚀 High Priority

---

## 🛠 Medium Priority

### Features

| Task                                     | Description                                                                                              | Status     |
| ---------------------------------------- | -------------------------------------------------------------------------------------------------------- | ---------- |
| **Theme Files (.smthemes)**        | Expose themes as editable files in`~/.config/spacemap/themes/`. Default greyscale theme, import/export | ✅ Done    |
| **Drag-to-Swap**                   | Swap window contents or move spaces by dragging a space number; drag app icons to move windows (strip and HUD) | ✅ Done    |
| **Custom Cell Colors**             | Allow per-space/app custom colors in config                                                              | 🔄 Planned |
| **Grid Gap/Padding Customization** | Add config options for spacing between cells                                                             | 🔄 Planned |
| **Multi-Monitor Awareness**        | Unified cross-display grid or one HUD per display                                                        | ✅ Done    |

### Performance

| Task                                | Description                                                 | Status     |
| ----------------------------------- | ----------------------------------------------------------- | ---------- |
| **CPU/Memory Optimization**   | Profile and reduce resource usage, especially in background | 🔄 Planned |
| **Reduced SwiftUI Rerenders** | Optimize HUD recreations during drag-and-drop               | 🔄 Planned |

---

## 🌌 Low Priority

### Features

| Task                          | Description                                                              | Status                 |
| ----------------------------- | ------------------------------------------------------------------------ | ---------------------- |
| **i18n Localization**   | Spanish, German, Italian, French, and other major languages              | ✅ Done (14 languages) |
| **Hotkey Conflicts UI** | Show menubar conflicts with other apps                                   | 🔄 Planned             |
| **Keyboard Navigation** | Arrow-key and vim-key navigation within HUD (currently handled via skhd) | ✅ Done                |

### Integration

| Task                            | Description                                                                                         | Status     |
| ------------------------------- | --------------------------------------------------------------------------------------------------- | ---------- |
| **Native Spaces Support** | Drop yabai dependency for native macOS Spaces                                                       | 🔄 Planned |
| **Other WM Support**      | Add support for aerospace/rectangle/etc.                                                            | 🔄 Planned |
| **Raycast Extension**     | Raycast extension to toggle HUD, change config (cell style, theme, grid size, etc.) from Raycast UI | 🔄 Planned |

### Build & CI

| Task                               | Description                                                                                                             | Status  |
| ---------------------------------- | ----------------------------------------------------------------------------------------------------------------------- | ------- |
| **Unit Tests**               | 944 tests across 106 files (+ mock) | ✅ Done |
| **GitHub Actions / CI**      | `ci.yml` (swift test + build on push/PR), `release.yml` (3 DMGs + checksums on tag), Dependabot                     | ✅ Done |
| **Architecture Builds**      | ARM64, x86_64, universal DMGs via`create-dmg`                                                                         | ✅ Done |
| **Homebrew Formula Updates** | Consolidated tap renders its own arch-conditional cask and follows the latest stable release                          | ✅ Done |

---

## 🐛 Known Bugs

| Bug                         | Description                                         | Status                                      |
| --------------------------- | --------------------------------------------------- | ------------------------------------------- |
| **Config Corruption** | Corrupt config overrides all settings with defaults | ✅ Fixed (backups to .bak before overwrite) |

---

## 🧪 Experimental Ideas

| Idea                      | Description                                                    | Status     |
| ------------------------- | -------------------------------------------------------------- | ---------- |
| **HUD Pinning**     | Separate hotkey for temporary (timed) vs permanent HUD display | ✅ Complete |
| **Window Rules**    | Move windows between spaces via regex matches                  | 💡 Concept |
| **Space Templates** | Predefined app layouts for quick setup                         | 💡 Concept |
