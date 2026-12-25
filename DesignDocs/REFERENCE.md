# Spacemap Reference

## Quick Commands

| Command | Description |
|---------|-------------|
| `make help` | List every target (default) |
| `make run` | Build, install, and launch the app |
| `make dev1` | Uninstall the app (use before code changes) |
| `make dev2` | Reinstall and launch after code changes |
| `make build` | Build release binary only |
| `make app` | Build and assemble the universal .app bundle |
| `make app-arm` | Build and assemble the arm64 .app bundle |
| `make app-intel` | Build and assemble the x86_64 .app bundle |
| `make app-universal` | Build and assemble the universal .app bundle |
| `make clean` | Remove build artifacts |
| `make config` | Create default config file if missing |
| `make distconfig` | Overwrite config with defaults |
| `make dmg` | Build the arm64 and the x86_64 DMG |
| `make dmg-arm` | Build ARM64 DMG |
| `make dmg-intel` | Build Intel DMG |
| `make sparkle-archive` | Build the universal zip for the Sparkle appcast |
| `make test` | Run unit tests via swift test |
| `make release-artifacts` | Build the DMGs and write `checksums.txt` |
| `make release VERSION=x.y.z` | Bump version, commit, tag locally, print the push command (no push) |
| `make install-cli` | Install CLI symlink to `/usr/local/bin/spacemap` |
| `make uninstall-cli` | Remove CLI symlink |
| `make permissions` | Show instructions for fixing Accessibility permission |

The old names `app-arm64`, `app-x86_64`, `dmg-arm64` and `dmg-x86_64` still work.

Only one instance runs per user. Launching the binary or CLI symlink again exits immediately; `--settings` is sent over the live socket first (falling back to a `spacemap://` deep link) and `--show-menu` uses the `spacemap://` deep link. The bundle declares `LSMultipleInstancesProhibited` and the app also has a runtime guard.

## CLI Usage (after `make install-cli`)

| Command | Description |
|---------|-------------|
| `spacemap --version` | Print version and exit |
| `spacemap --help` | Print help and exit |
| `spacemap --config` | Open config file in default editor and exit |
| `spacemap --trigger` | Toggle HUD visibility and exit |
| `spacemap --space <selector>` | Focus a yabai space and show the HUD; accepts 1–32, `prev`, `next`, `first`, `last`, `recent`, `mouse`, or a label |
| `spacemap --show-menu` | Show menu bar dropdown (app continues running) |
| `spacemap --settings` | Open settings window directly (app continues running) |
| `spacemap --status` | Print app path, config path, running state, and yabai availability; exit |
| `spacemap --status --json` | Same status plus spaces, focus, labels, and window counts as JSON; exit |
| `spacemap --print-config` | Print the resolved TOML without launching the app |
| `spacemap --update` | Forward an update check to the running app |
| `spacemap --update-font` | Forward a glyph-font update to the running app |
| `spacemap --config-preset NAME` | Apply a preset from `~/.config/spacemap/presets/` (switch saves edits into the outgoing preset first) |
| `spacemap --space-template NAME` | Apply a `[spaceTemplates]` entry to the focused space |

Deep links mirror these commands: `spacemap://toggle-hud`, `pin-hud`, `settings`, `menu`, `config`, `themes`, `update`, `update-font`, `space/<selector>`, `config-preset/<name>`, and `space-template/<name>`. Both forms parse one `DeepLinkAction` vocabulary; a flag that gains a link stays in step with it.

## Key File Locations

| File | Purpose |
|------|---------|
| `~/.config/spacemap/config.toml` | User configuration (reloads on HUD open; Settings applies hotkeys immediately) |
| `~/.config/spacemap/presets/` | One complete config.toml per preset, applied from Settings > Advanced or `--config-preset` |
| `/Applications/Spacemap.app` | Local `make run` install |
| `/usr/local/bin/spacemap` | CLI symlink (if installed) |
| `$TMPDIR/spacemap_<username>.socket` (`NSTemporaryDirectory()`) | Unix domain socket for yabai signals |
| `Console.app` | View logs (filter by "spacemap") |

## Config Keys Reference (TOML tables in `~/.config/spacemap/config.toml`)

| Table | Key | Default | Description |
|-----|-----|---------|-------------|
| `[grid]` | `cols` / `rows` | 8 / 2 | Grid dimensions 1–32; oversize clamps to 32, undersize resets to the default |
| `[grid]` | `maxSpaces` | 16 | Sets the default grid shape, clamped 1–32. Spaces yabai reports are always shown, so the grid grows a row instead of hiding them |
| `[grid]` | `cellStyle` | `rects` | `rects`, `hybrid`, `icons`, `thumbnails`, or `simple` |
| `[grid]` | `showMode` | `all` | `all` or `active` spaces |
| `[grid]` | `multiMonitorHUDMode` | `unified` | `unified` (one grid) or `separate` (one grid per display) |
| `[grid]` | `unifiedHUDVisibility` | `active` | In `unified` mode: `all` or `active` display |
| `[grid]` | `separateHUDVisibility` | `all` | In `separate` mode: `all` or `active` display |
| `[grid]` | `displayNavigationWrap` | `within` | Keyboard navigation: `within` one display or `between` displays |
| `[grid]` | `showSpaceNumbers` / `showSpaceNames` | true / true | HUD-cell labels (strip has its own `[glyphStrip]` key) |
| `[grid]` | `showIconStrip` / `showMultiAppIcons` | true / false | Per-cell app icons; per-window (true) or per-app (false) |
| `[grid]` | `hudIconSource` | `native` | Cell icons: `native` macOS images or `sbarFont` app-font glyphs |
| `[grid]` | `hudIconStripSeparate` | `false` | Give the HUD icon strip its own icon source |
| `[grid]` | `hudIconStripSource` | `native` | Strip icons when `hudIconStripSeparate` is true |
| `[appearance]` | `hudFontName` | `""` | HUD font family; empty means system |
| `[appearance]` | `hudFontSize` | `12` | Space-number point size, clamped 8...48 |
| `[appearance]` | `hudTextColor` | `""` | Optional hex override for HUD text. Empty follows the theme |
| `[appearance]` | `theme` / `mode` | `default` / `auto` | Color theme; `light`, `dark`, or `auto` |
| `[appearance]` | `themeLight` / `themeDark` | `""` / `""` | Per-appearance themes: `auto` switches on system appearance, pinned `light`/`dark` use their slot. Empty falls back to `theme` |
| `[appearance]` | `backgroundAlpha` | 0.3 | Shared HUD opacity 0–1 when `matchBackgroundOpacity` is on |
| `[appearance]` | `backgroundStyle` | `glass` | `glass` or `solid`; solid follows light/dark appearance while keeping the theme hue, and at zero opacity hides the fill |
| `[appearance]` | `glassStyle` | `regular` | Glass sub-type: `clear` (native light material), `regular` (frosted), or `tinted` (accent over a chosen material) |
| `[appearance]` | `glassClearVariant` / `glassRegularVariant` / `glassTintedVariant` | 11 / 0 / 2 | Private `NSGlassEffectView._variant` finish per style, 0–21. Settings lists named finishes per style. Clear: 11 Prism, 12 Sheer, 14 Crystal, 15 Hairline. Regular: 0 Frosted, 2 Milky, 4 Smoked, 6 Opal. Tinted: 9 Wash, 2 Vivid, 6 Deep, 4 Muted — the only variants that paint the accent, and a saved index outside that set falls back to Vivid so tinted glass never renders untinted. Any other saved value shows as Custom. Variant numbers and the probe approach follow [JulianWindeck/liquid-glass](https://github.com/JulianWindeck/liquid-glass) |
| `[appearance]` | `glassTintStrength` | `full` | How strongly tinted glass shows the accent: `light` (45%), `medium` (70%), `full` (100%). Scales the theme accent's alpha, so it works in every theme |
| `[appearance]` | `glassTintedMaterial` | `clear` | Material under the tint: `clear` or `regular`. Kept for config compatibility; on macOS 27 both render the same under a tint, so Settings no longer offers it |
| `[appearance]` | `glassClearOpacity` / `glassRegularOpacity` / `glassTintedOpacity` | 0.05 / 0.35 / 0.35 | Per-glass-style opacity 0–1. Glass clamps to its floor (clear 0.35, regular 0.40, tinted 0.45) so it never becomes a hole. Used when `matchBackgroundOpacity` is off |
| `[appearance]` | `solidOpacity` | 0.35 | Solid HUD fill opacity 0–1 (no blur; zero is fully transparent). The fill adapts to light/dark appearance while keeping the theme hue |
| `[appearance]` | `matchBackgroundOpacity` | false | Link all HUD styles to `backgroundAlpha`; the glass floor still applies |
| `[appearance]` | `hudShadow` | true | Draw HUD panel shadow |
| `[appearance]` | `hudCornerRadius` | 10 | Outer HUD panel corner radius, 0–60; space cells are unaffected |
| `[appearance]` | `spacesMatchBackground` | true | Clear cells, so the panel material shows through. When off, the cell layer below applies |
| `[appearance]` | `spacesBackgroundStyle` | `glass` | Cell layer: `none`, `solid`, or `glass` (only read when not matching). Solid follows light/dark appearance while keeping the theme hue |
| `[appearance]` | `spacesGlassStyle` | `clear` | Cell glass sub-type: `clear`, `regular`, or `tinted` |
| `[appearance]` | `spacesGlassClearVariant` / `spacesGlassRegularVariant` / `spacesGlassTintedVariant` | 11 / 0 / 2 | Cell glass finish per style, 0–21, same named finishes as the HUD |
| `[appearance]` | `spacesGlassTintedMaterial` | `clear` | Material under a tinted cell fill; kept for compatibility, clear and regular look the same |
| `[appearance]` | `spacesGlassTintStrength` | `full` | Accent strength on tinted cell fills: `light` (45%), `medium` (70%), `full` (100%). Independent of the HUD background strength |
| `[appearance]` | `spacesOpacity` | 0.5 | Cell fill or glass opacity 0–1 |
| `[appearance]` | `spacesCornerRadius` | 4 | Cell corner radius 0–60 for the custom cell layer |
| `[appearance]` | `uiScale` / `iconScale` | 0.5 / 0.5 | HUD scale / icon size, 0–1 |
| `[behavior]` | `hotkey` / `pinnedHotkey` | ctrl+space / none | Toggle hotkeys (applied immediately from Settings) |
| `[behavior]` | `glyphStripHotkey` | none | Show/hide hotkey for the glyph strip; session-only, never persisted |
| `[behavior]` | `hudMoveSpaceBackHotkey` / `hudMoveSpaceForwardHotkey` | none | Legacy HUD-only hotkeys that move the focused space one slot left or right. They still decode and are matched before `[hudKeys]`; edit the `moveSpaceBack`/`moveSpaceForward` actions instead |
| `[behavior]` | `hudNewSpaceHotkey` / `hudDeleteSpaceHotkey` / `hudCycleLayoutHotkey` | none | Legacy HUD-only hotkeys to create a space, delete the focused space, or cycle BSP, stack and float. They still decode and are matched before `[hudKeys]`; edit the `newSpace`/`deleteSpace`/`cycleLayout` actions instead |
| `[behavior]` | `hudPosition` | `center` | `center`, `top`, `bottom`, `custom` (table: `kind`, `x`/`y` fractions 0–1, optional `screen` display identity) |
| `[behavior]` | `autoHideTimeout` | 5 | Seconds before HUD hides (0 = never/pinned) |
| `[behavior]` | `searchAutoHideTimeout` | 0 | Seconds before the HUD hides while window search is active; 0 keeps it open until Return or Escape |
| `[behavior]` | `useArrowKeys` / `useVimKeys` / `useExtendedKeys` | — | **Removed** — replaced by per-action `[hudKeys]` bindings |
| `[spacePins]` | `<app name> = <space 1–32>`, e.g. `"Safari" = 3` | none | App name to space. Applied as runtime `yabai -m rule --add` labels starting `spacemap-pin-`; re-applied after a yabai restart. `.yabairc` is never written |
| `[spaceTemplates]` | `<name> = { layout = "bsp\|stack\|float", hotkey = "<hotkey>", pins = ["<app>", ...] }` | none | Named layout, optional HUD hotkey, and app pins applied to the focused space by `--space-template`, `spacemap://space-template/<name>`, or its HUD hotkey |
| `[hudKeys]` | `<command> = ["<hotkey>", ...]`, e.g. `newSpace = ["a"]` | vim keys + arrows for movement, `n`/`p` for next/previous space, action keys for first/last/recent/close/new/delete/layouts; move-space and cycle-layout unbound | One command map for every HUD key action. Each command is a TOML string array, and each string is a hotkey in the same form the Hotkey parser accepts elsewhere (`"a"`, `"escape"`, `"ctrl+left"`, `"cmd+shift+a"`). An empty list (`newSpace = []`) leaves the command unbound. Commands: `left`/`right`/`up`/`down`, `first`, `last`, `recent`, `close`, `newSpace`, `newSpaceAndFocus`, `deleteSpace`, `layoutBSP`, `layoutStack`, `layoutFloat`, `cycleLayout`, `moveSpaceBack`, `moveSpaceForward`, `previousSpace`, `nextSpace` |
| `[behavior]` | `jumpToSpaceEnabled` | false | Number-key space jumps (multi-digit supported) |
| `[behavior]` | `fuzzySpaceJumpEnabled` | true | Space names are typed inside the search entry (default `/`). Ignored when `showSpaceNames` is off. Press `/` (or Command-F) for a text-only window search where every letter types, Return focuses the match, arrows step matches, and Escape leaves |
| `[behavior]` | `focusSpaceOnWindowDrop` (+ `...Modifier`) | `never` (`command`) | `never`, `always`, or `modifier` (`command‖fn‖option‖control‖shift`) |
| `[behavior]` | `showHUDOnSpaceChange` | false | Auto-show HUD on yabai space change |
| `[behavior]` | `showBSPLayoutBadge` / `showStackLayoutBadge` / `showFloatLayoutBadge` | true | Which layout letters the HUD badge draws. Read only when `showSpaceLayout` is on |
| `[behavior]` | `hudSwipeLaunch` / `hudSwipeModifier` | `HUDSwipeLaunch` / `WindowDropFocusModifier` | `off` / `option`; launch modes `off`, `modifier`; modifiers `command`, `fn`, `option`, `control`, `shift`. In `modifier` mode a horizontal two-finger swipe with the modifier held opens or closes the HUD; Spacemap listens only and never blocks the swipe. Two-finger horizontal scroll over the open HUD steps spaces; vertical scroll steps rows |
| `[behavior]` | `hudSwipeInverted` | `false` | Invert swipe direction. Off, swipes follow the system scrolling direction (natural or not); on, Spacemap reverses it |
| `[behavior]` | `hudCreatesMissingSpaces` | `false` | A HUD jump past the last space creates the spaces in between first; yabai appends them, then the HUD focuses the requested one |
| `[behavior]` | `hudLeftClickAction` / `hudRightClickAction` / `hudMiddleClickAction` | `focusSpace` / `none` / `none` | What clicking a space cell does: `none`, `focusSpace`, `destroySpace`, `moveWindowHere`, `mergeWindows`, `toggleFullscreen`, `floatWindow`, `balanceWindows`. Settings > HUD > Space Clicks sets all three |
| `[behavior]` | `gridGrowsPastMaxSpaces` | `true` | Spaces above Max Spaces add rows instead of being hidden. Off caps the grid at Max Spaces |
| `[behavior]` | `hudSwipeSensitivity` | `medium` | How far a two-finger swipe travels before it steps a space, a row, or opens the HUD: `low` needs 90 pt, `medium` 55 pt, `high` 28 pt |
| `[behavior]` | `hudAnimationsEnabled` / `hudAnimationStyle` / `hudAnimationSpeed` / `hudSearchMode` / `hudEntranceStyle` | `Bool` / `HUDAnimationStyle` / `HUDAnimationSpeed` / `HUDSearchMode` / `HUDEntranceStyle` | `true` / `natural` / `regular` / `smart` / `fade`; one Search switch with Space Names and Windows and Apps under it; both on is Smart (a unique space name wins over a window match, otherwise windows are listed), Search off hides them and the key does nothing; curves `natural`, `springy`, `fast`; speeds `regular`, `fast`, `veryFast`, `slow`, `verySlow`; entrances `fade`, `slideFromLeft`, `slideFromRight`, `slideFromTop`, `slideFromBottom`, `scale`, `grow`, `contract`. Off makes HUD and strip fades instant |
| `[behavior]` | `hudSpaceTransition` | `fade` | How the focused border and cells change when switching spaces: `fade` (default crossfade), `slide` (border slides to the new cell), or `none` (instant). Timed by `hudAnimationStyle` / `hudAnimationSpeed`; ignored when `hudAnimationsEnabled` is off |
| `[behavior]` | `showHUDInteractionFeedback` | true | Draw typed-number and action notices over the HUD. Off hides the overlays only; actions still run |
| `[behavior]` | `spaceDropMode` | `content` | What a space drag does: `content` swaps the windows between spaces (any yabai build), `spaces` reorders the spaces themselves (needs a yabai build with space-move support) |
| `[behavior]` | `spaceDragFocus` | `stay` | Focus after rearranging spaces: `stay`, `destination`, or `source` |
| `[behavior]` | `windowDragFocus` | `destination` | Focus after moving an app icon to another space: `stay`, `destination`, or `source` |
| HUD drag | — | — | Drag a cell to rearrange spaces; drag an app icon to move its windows. Deduped icons move every window of the app, one-icon-per-window moves only that window |
| `[behavior]` | `showThumbnailWallpaper` | true | Draw the desktop wallpaper behind thumbnail cells. Off leaves the desktop transparent behind the windows |
| `[behavior]` | `presence` / `updateMode` | `menuBar` / `notify` | Where Spacemap appears: `dock`, `menuBar`, `both`, or `none`. `none` and `menuBar` use an accessory policy, so no Dock icon. Sparkle `auto‖notify‖off`; `off` disables automatic checks and downloads but keeps manual "Check for Updates" working |
| `[behavior]` | `menuBarDisplayMode` (+ `menuBarNearbyCount`) | `icon` (3) | `icon‖dots‖current‖nearby‖all`; nearby count clamped 1–16 |
| `[spaceNames]` | `showSpaceNames` / `namingMode` / `autoNameAppCount`; names in `[spaceNames.names]` | true / `custom` / 3 | Per-space names plus `[spaceNameProfiles]` sets (see Settings). `namingMode = "auto"` names each space after up to `autoNameAppCount` visible apps (1-3) in reading order, joined by `·` with `…` when more apps are present, in the HUD cells, strip labels, and fuzzy name jumps; typed names stay saved for `custom`. Auto names use the HUD's window rules, so helper or hidden windows do not name a space |
| `[glyphStrip]` | `enabled` / `theme` | false / inherits app | Enable the strip; empty theme follows the app theme |
| `[glyphStrip]` | `displayMode` | `floating` | `floating` panel or `menuBarItem` status item. Menu-bar mode keeps contents, clicks, hover, drags, corner radius, border, and the background tint; the glass blur is floating-only because a status item flashes on space switches; menu-bar mode drops free placement and vertical layouts |
| `[glyphStrip]` | `padding` / `lockPadding` | 4 / true | One padding for every side; unlock to use `horizontalPadding` and `verticalPadding` (0–40) |
| `[glyphStrip]` | `showSpaceNumbers` / `spaceLabelStyle` | true / `numbers` | Label run contents: the space number, the name from the active name profile, or both. A nameless space keeps its number; names shorten to 12 characters |
| `[glyphStrip]` | `showLayoutSuffix` / `showAppIcons` / `dedupeAppsPerSpace` / `maxIconsPerSpace` | true / true / true / 8 | Painted contents; layout letters follow `showBSPLayoutBadge` / `showStackLayoutBadge` / `showFloatLayoutBadge` |
| `[glyphStrip]` | `iconSize` / `indexSize` / `iconSpacing` / `indexPadding` / `spacePadding` / `autoResizeMaxLength` | 11 / 11 / 3 / 6 / 4 / 0 | Glyph metrics; `spacePadding` is the gap between space segments; auto-resize 0 is off, otherwise a width or height target |
| `[glyphStrip]` | `backgroundMaterial` / `cornerRadius` / `borderEnabled` | none / 20 / true | Backdrop for both strip modes; menu-bar mode resolves to `none` or `solid` only, and switching to it from glass saves `solid`; a saved glass material heals to `solid` on load. `cornerRadius` is the shape: half the strip height or more is a pill, 0 is square ends. |
| `[glyphStrip]` | `glassStyle` / `matchHUDAppearance` / `matchBackgroundOpacity` | regular / false / false | Appearance inheritance and per-style opacity |
| `[glyphStrip]` | `glassClearVariant` / `glassRegularVariant` / `glassTintedVariant` / `glassTintedMaterial` | 11 / 0 / 2 / clear | Private glass finish per style, 0–21, same named finishes as the HUD |
| `[glyphStrip]` | `glassClearOpacity` / `glassRegularOpacity` / `glassTintedOpacity` / `solidOpacity` / `backgroundOpacity` | 0.05 / 0.35 / 0.35 / 0.35 / 0.35 | Per-material opacity; glass keeps its floor |
| `[glyphStrip]` | `position` / `plainPosition` / `orientation` / `verticalLayout` / `customX` / `customY` / `customScreen` / `plainCustomX` / `plainCustomY` / `plainCustomScreen` / `lockPosition` | leftOfNotch / center / horizontal / inline / 0.5 / 0.5 / "" / 0.5 / 0.5 / "" / false | Placement. A notched display reads `position`; a display without a notch reads `plainPosition`, where `leftOfNotch`/`rightOfNotch` mean the screen's left/right edge. Free placement for either screen type uses `custom`, with its own screen fraction and display identity per type (`custom*` for notch, `plainCustom*` for plain). `lockPosition` is one global lock for both |
| `[glyphStrip]` | `hoverPadding` / `hoverCornerRadius` / `verticalPadding` / `margin` / `plainMargin` | 1 / 4 / 4 / 6 / 6 | Spacing and hover highlight; `margin` is the notch gap, `plainMargin` the screen-edge gap on a display without a notch |
| `[glyphStrip]` | `leftClickAction` / `rightClickAction` / `middleClickAction` / `scrollUpAction` / `scrollDownAction` | focusSpace / destroySpace / none / none / none | Segment click and scroll bindings. `previewSpace` shows that space's screenshot beside the strip. `previewScale` (0.5–2, default 1) sizes it; the screenshot itself is captured at the display's full pixel size |
| `[advanced]` | `socketHealthInterval` | 60 | Socket health check seconds (> 0); `showExtraWindows` lives here too. The Advanced pane also shows live Accessibility and Screen Recording status with request buttons and System Settings deep links |
| `[appFont]` | `updateMode` | `auto` | Glyph-font update policy (`manual` or `auto`); fonts are downloaded, not bundled |

## Development Workflow

1. `make dev1` (uninstalls app)
2. Remove Spacemap from System Settings → Privacy & Security → Accessibility
3. Make code changes
4. `make dev2` (rebuilds, reinstalls, launches)
5. Grant Accessibility permission when prompted

## Core Data Structures (`ConfigurationModels.swift` / `ThemeModels.swift` / `YabaiModels.swift`)

### `SpacemapConfig`
Stores the resolved configuration: decode, defaults, repair, and encode all walk the key table in `ConfigSchema.swift`.

| Property | Type | Source Config Key |
|----------|------|-------------------|
| `cols` | `Int` | `cols` |
| `rows` | `Int` | `rows` |
| `cellStyle` | `CellStyle` | `cellStyle` |
| `hotkey` | `HotkeyConfig` | `[behavior.hotkey]` |