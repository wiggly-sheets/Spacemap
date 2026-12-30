# Changelog

All notable changes to this project are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [2.6.0] - 2026-12-30

### Added

- Glyph strip `spacePadding` (default 4, 0–20): gap between one space segment's last glyph and the next segment's first glyph. Settings > Glyph Strip > Space Padding sets it.
- `[behavior] hudSpaceTransition` (default `fade`): choose how the HUD changes focused space: `fade` crossfades, `slide` moves the focus ring between cells, and `none` changes instantly. Settings > HUD > Animations > Space Transition sets it; the existing animation toggle still turns all HUD motion off.

### Changed

- Solid HUD, space-cell and glyph-strip fills now follow the app's light or dark appearance while keeping the theme's hue, so a light theme no longer paints a bright white surface in dark mode. Glass and theme colours are unchanged.
- Glass finishes are now split by material style instead of shared. Clear offers Prism (11), Sheer (12), Crystal (14), Hairline (15) and defaults to Prism. Regular offers Frosted (0), Milky (2), Smoked (4), Opal (6) and defaults to Frosted. Tinted keeps Wash (9), Vivid (2), Deep (6), Muted (4) and defaults to Vivid. Saved finish numbers outside a style's list still apply as Custom.

## [2.5.0] - 2026-12-22

### Added

- The GitHub Pages site is now a product page: feature tour, glass and theme notes, install steps and FAQ, illustrated with HUD screenshots.
- Separate light and dark themes: Settings > Appearance now offers Light Theme and Dark Theme pickers alongside Theme. Auto switches between them with the system appearance, Light and Dark pin their slot, and leaving both on Use Theme pins the single Theme in every mode.
- Glyph strip `hideBehindWindows` (default `false`): hides the strip while another app's window covers it, so apps that fill the display without native fullscreen, such as menu-bar-hiding maximise utilities, are not overlaid. Settings > Glyph Strip > Hide Behind Windows turns it on.
- Glyph strip `drawOverMenuBarItems` (default `false`): paints the strip over menu bar items instead of clipping it into the free stretch before them, so a long strip stays whole. With no strip background configured, the strip paints a softened capture of the bar underneath, so covered items disappear and the strip keeps the bar's own colour. Covered items stop responding to clicks while it is visible. Settings > Glyph Strip > Draw Over Menu Bar Items turns it on.
- Glyph strip `revealOnTopEdge` (default `false`): with Hide Behind Windows on, resting the pointer against the top edge of the screen shows the strip again, the way an auto-hidden menu bar returns. Settings > Glyph Strip > Reveal at Screen Top turns it on.
- Theme Library search takes Cmd-F from anywhere in the window and Escape clears the query. Theme cards backed by a real file (installed or bundled) drag to Finder as that .toml file; cards with no file behind them do not drag.
- Settings has a toolbar sidebar toggle, remembered across launches, like other sidebar windows.
- Edit > Undo covers Settings changes: pausing after an edit, applying a preset or importing a config can each be undone in one step, with Redo re-applying it. A focused text field keeps its own typing undo.

### Changed

- Sources are grouped into domain folders (HUD, Yabai, Config, Settings, GlyphStrip, App, System, Glass, Thumbnails) with `Sources/spacemap/ARCHITECTURE.md` describing where each kind of change belongs. The written config format is now locked by a golden round-trip test.
- HUD panels are built during launch warmup without being shown; spaces and windows are fetched in parallel; large image caches are capped and captures eased under Low Power Mode.
- Releases publish arm64 and x86_64 disk images only; a universal zip of the same app feeds the Sparkle appcast, so updates still reach every Mac.
- Launching without Accessibility still asks macOS to trust the app, opens the privacy pane, and on a normal launch shows the draggable app card for when the app is missing from the list. A launch that follows the app replacing its own process after revocation skips the card, so granting access again is just the toggle. In Settings, the card appears whenever Open System Settings is used, because the trust bit can stay true after a revocation.
- Text and symbols drawn on the system accent (the setup header icon, the Active profile badge) now pick black or white by contrast against the resolved accent, so a light accent such as yellow stays legible instead of taking white text.
- Minimum system version is now macOS 14 (Sonoma). Ventura support ends; thumbnail cells already required macOS 14, so no feature is lost for current users.
- Settings gains a View menu with Show/Hide Sidebar (Control-Command-S), matching its toolbar sidebar toggle, and the toggle label follows the sidebar state. Settings and setup text now uses system text styles instead of fixed sizes, and window-opening buttons use a trailing ellipsis. Theme cards and space-name profiles now offer their commands from a right-click menu as well as their buttons, the Settings sidebar rows follow system text styles instead of fixed sizes, and Browse Themes ends in an ellipsis because it opens the Theme Library window.
- Settings reopens on the pane it was last closed on. Scroll position and subsection still reset, and an unrecognised stored pane falls back to General.
- Deleting a space-name profile now asks for confirmation naming the profile. Cancel leaves profiles, the active profile and the edited names unchanged.
- The Settings sidebar is now a selection list: arrow keys move through panes and sections with the system focus ring and highlight, VoiceOver announces the selected row, and the disclosure chevron toggles expansion only. Detail scrolling still moves the highlight, and sidebar search still jumps to the picked section. Reopening Settings lands on the subsection that was showing, scrolled to it.

### Fixed

- The Theme Library and editor keep the Light/Dark slot they showed when the Appearance pane opened, so a mode switch no longer retargets them or drops unsaved editor colours.
- Glyph strip clipping and its draw-over-menu-bar cover were rebuilt around one geometry model, one measurement source and one surface decision. Switching the strip's position no longer reuses the previous anchor's menu bar measurement, so the clip matches the side it is on. A front-app switch re-measures and re-applies the frame at once instead of on the next poll, other apps' status items come from Accessibility's hit test and are no longer pulled left onto items it had excluded, a promoted solid cover now casts the same shadow as a configured one, and a steady-state refresh no longer re-orders the panel over the menu bar.
- Glyph strip preview no longer hides on a repeat swipe over the same space: swiping the space keeps its preview open and restarts the dismiss timer. A strip clipped by menu bar items also no longer collapses to nothing when an item sits right at its anchor edge (it shows a partial first segment instead), re-measures when bar items move while it sits idle or the front app changes, and a too-long strip clips at its side of the notch instead of sliding its glyphs under the camera housing. With Hide Behind Windows on, resting the pointer on the strip itself now counts as revealing it, so moving onto a glyph to swipe does not hide the strip mid-gesture.
- Typing a fuzzy space name no longer pops a headline over the grid once the name resolves: the prefix and the name draw as the same compact card the window search uses, so the entry reads as one search, not a banner.
- Opening the HUD after a while no longer flashes the grid from its last fetch: the first paint waits for the show fetch, and a running app's icon is resolved before that paint, so cells do not start on stale apps or fill in a moment later. A fetch that stalls past 0.25s falls back to the cached grid so the HUD still opens.
- The HUD no longer repeats the last non-empty grid once yabai reports no spaces: an empty result is shown as empty. A refresh that follows a mutation also stops falling back to the grid from before it; a fresh pair is used even when a generation bump kept it out of the cache.
- Taking Accessibility away from a running instance now releases its event taps instead of leaving them to swallow clicks and keys. The tap paths check permission against a real Accessibility call, treat a tap macOS disables after the user revokes access as a revocation instead of re-enabling it, and replace the process when a revoked tap cannot be released in place. A transient AX error, or a stalled check on its own, still leaves the app running as before; only a tap macOS disables after the user revokes access can replace the process without a confirmed answer.
- The glyph strip in menu-bar mode now exposes each segment to VoiceOver (spaces as buttons, the display separator as static text), matching the floating strip: labels name the space, its apps and the current space, and pressing a segment runs the same left-click command as the mouse (focus the space, or create one from the add segment) with no drag involved.
- Theme Library Remove now moves the theme file to Trash instead of deleting it permanently. Bundled themes stay read-only, and a failed move reports through the library error line instead of reloading the theme list.
- Deleting a config preset now moves its file to Trash instead of deleting it permanently, matching theme removal. The active-preset marker beside the presets is still removed outright, and the current settings stay as they are.
- Settings pane jumps and first-run step changes now honour Reduce Motion, running without animation when it is on. The setup window also opens with nothing focused, matching Settings, About and the Theme Library.

## [2.4.0] - 2026-12-05

### Added

- Opt-in performance marks (`SPACEMAP_PERF=1`) around HUD render, frames and present, with `scripts/perf.sh` and `DesignDocs/PERFORMANCE.md` recording the budgets.
- Advanced > Configuration has Run Setup Again, which reopens first-run setup and saves its answers to the current config.
- First launch opens a four step setup: permissions, HUD hotkey, grid columns and cell style, and number-key jumps. Accessibility must be granted to continue; Screen Recording is optional and can be granted later from thumbnails or a space preview. "Set Up Later" skips the rest.
- HUD space cells take configurable mouse actions: left click (default Focus Space), right click and middle click can each be None, Focus Space, Destroy Space, Move Focused Window Here, Merge Windows, Toggle Fullscreen, Float Window or Balance Windows. Settings > HUD > Space Clicks sets them.
- Screen Recording requests show the same draggable Spacemap icon helper when it is needed: switching to Thumbnails cells, launching with Thumbnails already set, or the first glyph strip preview, as Accessibility, labelled for the Screen Recording pane, on a borderless glass card that appears even when macOS approves without a prompt. The helper is a borderless glass card instead of a titled grey window, and it now appears even when macOS approves the request without showing its own prompt.
- Glyph strip scroll bindings (`scrollUpAction`, `scrollDownAction`) and a `previewSpace` action that floats that space's screenshot beside the strip, below it near the menu bar and above it near the bottom of the screen. The preview captures that space at the display's full pixel size and on demand, so it works without opening the HUD in Thumbnails style, and choosing a Preview Space action asks for Screen Recording when it is missing. Preview Size scales it from half to double, and a missed window capture is retried once against a fresh window list so a space no longer renders empty. One two-finger swipe or wheel notch performs one action, so scrolling again on the same space reliably hides the open preview, while the timeout still closes it when untouched, the card keeps one size while loading, and the desktop picture is cached so repeat previews skip that capture.

### Changed

- Permissions lead the General pane, and Run Setup Again sits in its own Setup section there instead of under Advanced > Configuration.
- The setup window is restyled: a step header with progress, card rows for each permission, a monospaced hotkey field, a live column preview with a segmented cell style picker, and number keys shown as keycaps. The title bar is hidden so the content fills the window.
- Permissions move to Settings > General, since first run depends on them. Settings search also names the group a result sits in, and Hotkeys > Global and App is now Global Shortcuts.
- Settings > HUD > Space Pins picks an app in a Finder panel instead of a list of installed names, and each pin reads as a row with its space beside it. Settings is regrouped by purpose: Space Pins and Space Templates move to Spaces > Rules, HUD splits into Appearance, Interaction, Motion, Search and Feedback, and vague titles are renamed (Position, Cell Style, Menu Bar Icon, Configuration).
- On macOS 27 and later the permission is called Device Control and Data Access in Settings and in the drag helper; earlier versions still say Accessibility.

### Fixed

- Opening the HUD no longer re-registers a visible panel onto the active space, which made the window server play a space-change animation as the HUD appeared.
- A wedged yabai keeps showing the last grid instead of blanking it, desktop wallpaper captures expire after 30 s, and perf marks also appear as Instruments signposts.
- Launch warmup no longer lets a late icon load present the HUD on its own, preview bitmaps are released when the preview closes, and the desktop capture cache keeps its stated two entries.
- Spaces other than the active one render their windows again: macOS 27 ScreenCaptureKit refuses off-screen windows (-3811), so those captures fall back to the legacy window-image symbol, which now asks for that window alone so the dock, menu bar and Spacemap's own preview stay out. This covers HUD thumbnails and the glyph strip preview.

## [2.3.0] - 2026-12-04

### Added

- Spaces can go past macOS's 16-space limit up to 32. Space Pins, Max Spaces and every space-number field take a typed value with arrows, and anything above 16 shows a red warning that yabai is using an undocumented API Apple can break.
- Shortcuts actions: Toggle HUD, Focus Space, Apply Space Template, and Pin App to Space. Set Space Layout, Move Window to Space, Create Space, Destroy Space (with Confirm), and Get Space Status (returns the focused space and count) join them. The app's intent metadata is generated during `make app` from the Swift constants the compiler already emits, so no Xcode project is needed.
- Search has one master switch. Off, the key does nothing instead of opening an empty box, and its sub-switches hide; on, Space Names and Windows and Apps can each be chosen.
- Space number jumps create the spaces they skip, up to yabai's limit of 16, the same as jumping with the arrow keys.
- Search has its own [hudKeys] bind, defaulting to `/`. Search Auto-hide sets how long the HUD waits while a query is active; 0 keeps it open until Return or Escape.
- `[behavior] gridGrowsPastMaxSpaces` (default on) chooses whether spaces above Max Spaces add rows or stay capped. Settings > Grid has the toggle.
- `[spaceTemplates]` stores named layouts with app pins and an optional `hotkey`. Applying a template sets the focused space's layout and pins its apps there, from Settings, a HUD hotkey, `spacemap --space-template NAME`, or `spacemap://space-template/<name>`.
- `[spacePins]` pins an app to a space, so its windows open there. Spacemap adds the rule to the running yabai and re-adds it after a yabai restart; your `.yabairc` is never touched. Settings > HUD shows the pins with a space stepper and the generated rule text.
- `spacemap://` links now cover the CLI: `update`, `update-font`, `space/<selector>` (the same selectors as `--space`), and `config-preset/<name>`. Both the flags and the links read one action vocabulary, so they cannot drift apart.
- `spacemap --status --json` prints the version, paths, running and yabai state plus every space's index, display, label, focus, visibility, and window count. `--json` alone is ignored so it never starts a second copy.
- `[behavior] hudEntranceStyle` gains `grow` and `contract`. Grow starts the HUD small and expands it into place; Contract starts it large and settles it down. Both keep the panel frame fixed, so the grid is not re-laid-out mid-animation.
- `[behavior] hudAnimationSpeed` now sets how long every HUD animation runs: `regular`, `fast`, `veryFast`, `slow`, or `verySlow`. It scales the chosen motion curve, so timings no longer need their own preset. Settings > HUD Feedback shows a Speed picker below Motion.
- `hudCreatesMissingSpaces` (default off): a HUD jump past the last space creates the spaces in between, then lands on the space you picked. Applies to typed numbers and arrows.
- Trackpad gestures: `[behavior] hudSwipeLaunch` (default `off`) opens or closes the HUD when you hold `hudSwipeModifier` and swipe two fingers sideways. Two-finger scroll over the open HUD steps spaces sideways and rows up or down. Spacemap listens to scroll events without blocking them. Swipes follow your system scrolling direction; `hudSwipeInverted` reverses it, and `hudSwipeSensitivity` (low, medium, high) sets how far a swipe must travel. Settings > HUD Trackpad sets all of it.
- Typing a space number or name now dims every space that does not match the prefix, so the target cell stands out before the jump.
- `[appearance] glassTintStrength` sets how strongly tinted glass shows the theme accent: `light`, `medium`, or `full` (default). Settings > Appearance shows it whenever the glass style is Tinted.
- `[appearance] spacesGlassTintStrength` does the same for tinted space cells, with its own value and a Cell Tint Strength picker; the cell Tinted Material picker is gone for the same reason as the HUD one.
- Settings has a search field in the sidebar. Typing a word or two lists the matching panes and sections with the pane name, so options no longer need hunting through panes.
- Settings > Grid draws a small cell grid beside each Grid Layout option, so 4×2 and 2×4 read at a glance instead of as numbers.
- Window search ranks matches instead of listing them in window order: app name, then title, then prefixes, then fuzzy subsequences, so the most likely window is selected first.
- Press `/` (or Command-F) in the open HUD to search windows without letters firing their keys: every letter and digit goes into the query, Return focuses the match, arrows step through matches, and Escape leaves search. Window search also ranks its results, so the likeliest app or title comes first. Commands outside search are unchanged.
- Window search lists its ranked matches best first, the way a fuzzy finder does, and the selected row is marked. The search prompt itself is no longer struck through.
- Space names are typed inside the search entry: press the Search Windows key, then type. A bare letter is never text, so `w` still means Delete Space.
- Settings > HUD has a Search master switch with `Space Names` and `Windows and Apps` under it, shown only while Search is on. Both on is Smart: a unique space name wins over a window that also matches, otherwise windows are listed. Number jumps keep their own toggle.
- Window search keeps only the best eight matches, so the list and the arrow keys always agree.
- Window search reads the title yabai already reports, with the window server only as a fallback. Typing a word from a page title now finds that window even when Screen Recording is off.
- Typed search text, number feedback and notices sit on a translucent rounded backing, so they stay readable over the glass grid.
- `[behavior] hudSearchMode` chooses what typed letters match: `spaces` jumps by space name, `windows` searches window titles and app names, and `smart` (default) prefers a unique space name and otherwise searches windows. Window matches show a position and label in the HUD; arrow keys cycle matches and Return focuses the selected window. Settings > HUD Feedback shows a Search picker.

### Changed
- Settings > Grid lists every shape for the Max Spaces count, including ragged ones written out in full ("4×1 + 3" for 7 spaces at 4 columns), and rows follow the real space count instead of forming a forced 7×1. A new Max Spaces value starts close to square.
- The HUD grows rows instead of hiding spaces. `maxSpaces` still picks the default shape, but every space yabai reports is shown, up to 16: 10 spaces at 4 columns now render three rows rather than dropping spaces 9 and 10.
- Settings help no longer takes a row of its own: every note hangs off an info marker beside the control's label or the section title, and the text follows the current choice where it depends on one. Hover shows the tooltip, click pins it. Most texts are shorter.
- Glass finish pickers now list the looks that read differently on screen instead of 22 numbered variants, and each style gets its own list. Clear and Regular: Frosted (0), Milky (2), Smoked (4), Opal (6), Prism (11), Sheer (12), Crystal (14), Hairline (15). Tinted: Wash (9), Vivid (2), Deep (6), Muted (4) — names describe the tint, not a colour, and only these variants actually paint the accent, so the tint is never silently missing. New configs default to Frosted, or Vivid for tinted; a saved number outside the list still applies and shows as Custom. The Tinted Material selector is gone: clear and regular materials render identically under a tint on macOS 27, so the saved `glassTintedMaterial` value is accepted but has no visible effect.

### Fixed
- Clicking a drawn placeholder cell creates the missing spaces first when Create Missing Spaces on Jumps is on, then focuses the one clicked.
- Window search keeps the HUD open until you confirm a match or press Escape; it no longer disappears on the auto-hide timeout while you are still typing.
- Arrows that land on a drawn placeholder cell create that space when Create Missing Spaces is on, instead of silently doing nothing.
- Arrow keys follow the rows you see in a ragged grid: with 8 spaces at 5 columns a short second row sits centred, so Down from space 2 lands on 6 and a wrap from the last row picks the cell drawn above or below the current column. Arrows also count the empty placeholder cells the HUD draws, refuse to land on one, and can reach spaces above Max Spaces.
- The menu bar glyph strip hover highlight is inset the same amount on all four sides, so it no longer hugs one edge.
- Tinted glass now always shows its tint. Only variants 2, 4, 5, 6, and 9 paint the accent, so the tinted finish list offers those four looks (Wash, Vivid, Deep, Muted) and any other saved variant falls back to Vivid instead of rendering untinted.
- Two-finger scroll gestures over the open HUD now step rows up and down as well as spaces sideways.
- The HUD `scale` entrance now scales the drawn content instead of animating the window frame. Animating the frame raced the SwiftUI layout pass, so the grid could be clipped and appear to slide in during the first part of the entrance.

## [2.2.3] - 2026-12-02

### Added
- `[glyphStrip] plainPosition` and `plainMargin` place the strip on a display without a notch, independently from the notch anchors. Notch presets on a plain display no longer jump to the screen edge; the default is centred. Settings > Glyph Strip shows one position picker per screen type.

### Changed
- Custom glyph strip position and display identity are now saved separately for notched and plain displays. `plainCustomX`, `plainCustomY`, and `plainCustomScreen` hold the plain point. Lock Position stays one global toggle for both screen types.

### Fixed
- The HUD now follows a space switch. Its panel could stay registered to the space where it was last ordered out, so the HUD vanished on other spaces while the keys kept navigating the grid behind it.
- The floating glyph strip now stays hidden in native fullscreen when yabai reports the flag on the Space rather than the window, and returns when fullscreen ends.
- The floating glyph strip is reattached to the active space after a space switch. Leaving native fullscreen could leave the panel pinned to the space where fullscreen started, so the strip disappeared on every other space until the app restarted.
- A notch-anchored glyph strip no longer parks against the far left or right screen edge on a display without a notch. Plain displays default to centred until their own placement is set.
- A custom-position glyph strip can be dragged into the menu bar row. It now rises above the menu bar there, so it stays visible and clickable; below the row it keeps the floating level.

## [2.2.2] - 2026-11-21

### Fixed
- The glyph strip now hides while Mission Control or Exposé is on screen, so it is no longer copied into every space thumbnail. Detection uses the same window-server shield check as menu-titles, and needs no setting: the strip always hides there and returns when Mission Control closes.
- The HUD also hides while Mission Control or Exposé is on screen, and refuses to open until it closes, so it no longer appears in space thumbnails. It shares the glyph strip's detection and needs no setting.

## [2.2.1] - 2026-11-21

### Fixed
- The app no longer relaunches itself when macOS answers a permission probe with a transient AX error such as `kAXErrorCannotComplete`, or when a permission check stalls. Only a disabled Accessibility API or a revoked trust bit counts as a revocation. Real revocations still release the event taps and relaunch the app.

## [2.2.0] - 2026-11-20

### Added
- `[hudKeys]` gains the `previousSpace` and `nextSpace` commands, bound to `p` and `n` by default, stepping through existing spaces and wrapping at either end. Empty grid cells in an `.all` grid are skipped, and in separate mode the step stays on the focused display. Every existing HUD key keeps its default, and both commands can be rebound or unbound in Settings > Hotkeys.
- Typed letters for a space-name jump now show the prefix struck through in the drop-target colour while no existing space name matches it, the same miss style as a typed space number that does not exist. A prefix that matches clears the strike as soon as it resolves. Letters bound to an active `[hudKeys]` command still run that command instead of entering the prefix.
- `[behavior] fuzzySpaceJumpEnabled` (default `true`) and a Settings > Hotkeys > Hotkeys toggle, "Jump to Space by Name", turn space-name letter jumps off without disabling number jumps. The two jump toggles are independent. The toggle reads off and the jump is ignored while space names are hidden; the saved value returns when names are shown again.
- The menu-bar glyph strip now paints the background material from the same `[glyphStrip]` keys as the floating strip. Menu-bar mode offers solid or transparent only; selecting it while Liquid Glass is saved switches the material to solid, as does loading such a config, because a status item cannot host a backdrop blur without flashing black on space switches. Anything else paints the solid fill. Corner radius, border, and theme are shared. The floating strip keeps the real glass and its variant.

### Changed
- The glyph strip has one background shape instead of a shape picker: `cornerRadius` alone decides between square ends (0), a rounded rectangle, and a pill (half the strip height or more). `shape` is no longer written or read. A transparent background no longer offers a shape or radius to set.

### Fixed
- The menu-bar glyph strip's hover highlight now covers the whole segment, including the left edge of a space number.
- The floating strip's hover highlight uses the theme colour instead of the system selection colour.
- A transparent floating strip no longer gives every glyph a black outline: the panel only casts a window shadow when it paints a backdrop.
- Vertical padding now grows a free-placed horizontal strip, so Same Padding on All Sides changes the top and bottom gaps as well as the sides. An anchored strip stays the menu-bar row height.
- Settings > Glyph Strip hides Shape and Background Corner Radius while Background Material is Transparent, because no background is drawn to shape. Matching the HUD still shows the picker, since the HUD's material may draw one.

## [2.1.0] - 2026-11-20

### Added
- `[spaceNames] namingMode` (`custom`, `auto`) lets spaces name themselves. In `auto` mode each space takes up to `autoNameAppCount` (1-3, default 3) visible apps in reading order, joined by `·` with a trailing `…` when the space has more apps than shown; that name feeds the HUD cells, `names`/`both` strip labels, and fuzzy name jumps. Typed names and profiles stay saved and reappear when you switch back to `custom`; auto names are never written to the config. `custom` is the default and keeps today's behavior.
- Typing letters with the HUD visible fuzzy-matches space names and jumps: the typed prefix matches names by exact prefix first, then as an in-order subsequence, and jumps as soon as one named space matches. It collects for 0.3 s while several spaces still match, Backspace deletes a character, and Escape (when unbound) cancels the prefix. It shares the `jumpToSpaceEnabled` toggle and the digit readout with number entry; unnamed spaces are not candidates. Letters already bound in `[hudKeys]` or the legacy `[behavior]` keys still run their command.
- `[glyphStrip] spaceLabelStyle` (`numbers`, `names`, `both`) shows a space's name from the active space-name profile in the strip's label run, in place of or beside its number. A space with no name keeps its number; names longer than 12 characters are shortened with an ellipsis. The default `numbers` keeps today's strip unchanged.
- `[hudKeys]` gains the `moveSpaceBack`, `moveSpaceForward`, and `cycleLayout` commands, so the space-move keys and layout cycling are configurable in the same table as every other HUD key. They start unbound, like their old `[behavior]` keys.
- CLI commands for `--status`, `--print-config`, `--update`, and `--update-font`. Status reports the app path, config path, running state, and yabai availability; config printing emits the resolved TOML without launching the app; the update commands forward to the running app. `--version` also reads the app bundle through the CLI symlink instead of printing "Unknown".
- Every HUD action now has user-configurable shortcuts in Settings > Hotkeys and the `[hudKeys]` table. Defaults remain vim keys and arrow keys for movement, with the existing action keys for first/last/recent space, close, create, delete, and layouts.
- Config presets: a preset is one complete config.toml under `~/.config/spacemap/presets/`, applied from Settings > Advanced > Config Presets or with `spacemap --config-preset NAME`. Switching saves the current settings into the outgoing preset first, so edits made while a preset is active survive the next switch. Create a preset from the current config, from defaults, or from another preset.
- Import and export a full config file from Settings > Advanced. Exports leave out font install state, which is machine state rather than taste.

### Changed
- Every CLI flag now lives in one table that parse, the post-launch actions, single-instance forwarding, and the delivery check read, so flag recognition is table-driven across those four call sites. New parsing tests cover it. DEBUG builds now honour `--settings` and `--show-menu` at launch because that delivery check lost its `#if !DEBUG` gate; the App entry gate stays so an Xcode debug run still launches the HUD. Release behavior is unchanged: no flag, output, exit code, or socket command differs. Help text and the restart script still list their flags by hand.
- Settings now edits one `SettingsDraft` over the whole config instead of ninety separate seeded fields, and writes through a 0.5 s debounce: a burst of edits becomes one file write. The debounce is flushed on a pane switch, on window close, on quit, and before a preset apply or import, so an edit is never lost and never lands on a config that was just replaced.
- The Settings window draws its backdrop with `NSVisualEffectView` on every macOS version. `NSGlassEffectView` behind editable SwiftUI content flashed black while typing on Tahoe; behind-window blending still samples the desktop through the transparent window.
- HUD space names shrink to fit the cell width on one line, down to a third of the font size, instead of wrapping to two lines or overflowing long auto-generated names.
- Settings > Space Names shows the derived read-only names while auto naming is on, refreshed from the live spaces, instead of graying out the stored custom names. Switching back to custom still brings those names back.
- Launch now opens the relevant privacy pane when a permission is missing: Accessibility (titled Device Control and Data Access on macOS 27) before the drag helper, and Screen Recording when thumbnails are on.
- HUD window logic is split into two modules: showing, hiding, refresh staleness, and auto-hide live in `HUDPresenter`; space create/destroy/layout/move (with their yabai settle polling) live in `HUDSpaceCommands`. Internal only: fades, auto-hide timing, and refresh cadence are unchanged.
- Every HUD key now runs through one command map and one dispatch entry. The five `[behavior]` HUD hotkeys (`hudMoveSpaceBackHotkey`, `hudMoveSpaceForwardHotkey`, `hudNewSpaceHotkey`, `hudDeleteSpaceHotkey`, `hudCycleLayoutHotkey`) still decode from existing files and feed that map as bindings, and they are matched before `[hudKeys]` exactly as before, so a config with both keeps the scalar binding. Settings > Hotkeys > HUD Keys now lists one editor per command, including the space-move and cycle-layout keys; saving folds any legacy scalar binding into the map and writes those scalar keys unbound.
- Both panels now store their position one way in `config.toml`: a fraction of the screen plus the display's identity. The HUD's custom position rides in `[behavior.hudPosition]` (`x`/`y` plus an optional `screen`), and the free-placed glyph strip uses `[glyphStrip] customX`/`customY`/`customScreen`, so a position survives monitor changes and one placement fix covers both surfaces. Saved positions reset once on upgrade: re-drag the HUD or the strip to place it again.
- `config.toml` now reads and writes through one schema table (`ConfigSchema`) for every key: decode, defaults, repair, and encode walk the same declarations, and the partial-values holder (`ConfigValues`) plus the `AppConfig` facade are gone. A repaired value now reaches the file on the repair save itself, so an out-of-range entry such as `spacesCornerRadius = 999` becomes the clamped value as soon as the config is re-saved instead of surviving until a later load rewrites it. Applying a preset resolves its text against the defaults and repairs first, so an invalid preset value lands in `config.toml` already healed.
- A free-placed glyph strip now measures the full screen, not the safe/visible frame, when it saves and replays its position; the safe area only decides when a tall strip wraps into extra columns. A dragged strip can therefore sit behind the Dock or the menu bar and stay there.
- `SpacemapConfig` is the name of the whole-app config value; `GridConfig` is gone.
- All three event taps (global hotkeys, window drag, HUD keys) now share one host (`EventTapHost`) for install, teardown, health checks, and permission-revocation recovery, with each consumer declaring only its event mask, thread placement, and handler. The fn-modifier rule no longer differs between global and HUD matching: a HUD binding with extra non-relevant modifiers now matches, and function-key bindings match without holding fn, same as global hotkeys. Tests inject the tap factory and the relaunch hook, so no test can restart the test host.
- The `[grid]` section of `config.toml` now reads and writes through one schema table (`ConfigSchema.gridFields`): decode, defaults, range repair, and section flattening walk the same 16 keys; the emitted TOML walks the same 15 grid lines plus the existing `[behavior]` line for `showThumbnailWallpaper`. Written output is byte-identical to the previous writer.
- The `[appearance]` section of `config.toml` now reads and writes through `ConfigSchema.appearanceFields`: the same table drives decode, defaults, repair (out-of-range appearance values the decoder accepts are clamped in memory when the file is repaired; values the decoder rejects fall back to defaults), section flattening, and the 30 emitted lines. Written output is byte-identical to the previous writer.
- The `[behavior]` section of `config.toml` now reads and writes through `ConfigSchema.behaviorFields` and `ConfigSchema.tableFields`: one declaration per key drives decode, defaults, repair (frequent-repair keys flag a rewrite; animation, drag-focus, and drop-mode enums heal silently), section flattening, the 23 scalar lines, all eight hotkey tables, `[hudKeys]`, and `[behavior.hudPosition]`. Written output is byte-identical to the previous writer.
- The `[advanced]` section of `config.toml` now reads and writes through `ConfigSchema.advancedFields`: the same table drives decode, defaults, repair (the socket-health interval clamps to 1...3600, and a missing `refuseUntrustedYabai` heals without a rewrite), section flattening, and the three emitted lines. Written output is byte-identical to the previous writer.
- The HUD panel and the glyph strip now share one panel presentation module (`PanelPresenter`) and one screen module (`ScreenContext`): panel creation, alpha fades, drag mechanics, quartz-frame flips, screen lookup, safe-area/dock detection, and fullscreen detection live in one place instead of two hand-rolled copies. `HUDGeometry` folded into `ScreenContext`. Panel behavior, fade ordering, and config formats are unchanged.
- Glyph strip rendering is now one `SegmentLayout` value from the pure model: slot frames, run frames, and the drag window mapping come from one render pass, the floating panel caches that render per bounds, and the menu-bar item caches the same render per button bounds. Per-run paint colour is applied when each run's attributed string is built rather than stored in the layout. This replaces the duplicated hit tests and the second window mapping in the panel. Frames, hit areas, and drag payloads are unchanged.
- HUD navigation is now edited as individual action bindings instead of the arrow-key, vim-key, and extended-key toggles. Each action accepts several shortcuts, and an empty list leaves that action unbound.
- Local installs, the CLI symlink target, and the move-to-Applications prompt now use `/Applications` again. `make run` installs there, and a copy in `~/Applications` no longer counts as installed.
- Theme loading, saving, and the editor's TOML writer are split into a pure `ThemeCodec` (parse a theme, format a colour, render the saved file) and a `ThemeStore` that takes its themes directory by injection. Every surface — HUD, glyph strip, Settings, Theme Library, deep links — shares the one store `SpacemapServices` owns, replacing the `ThemeManager` singleton. Theme files, the saved TOML shape, and the 20 bundled themes are unchanged.
- The yabai queries, the Spotlight icon lookup, and the yabai codesign trust check now run through one `ProcessRunner`: child spawn, drained stdout/stderr, exit status, and the SIGTERM-then-SIGKILL timeout policy live in one place instead of three hand-rolled copies. Timeouts, arguments, and output handling for yabai queries are unchanged.

### Removed
- Config parsing no longer accepts pre-2.0 key names: `hideMenuBarIcon`, `useThemeTint`, `glassAmount`, bare boolean `glyphStrip`, `backgroundStyle = "transparent"`, direct numeric keys under `[spaceNames]`, and per-style opacities that inherited `backgroundAlpha`. Missing per-style opacity keys now fall back to that style's own default.
- `customHUDX`/`customHUDY`, the glyph strip's `xOffset`/`yOffset` keys, and the `spacemap.hudCustomScreenIdentifier` UserDefaults entry are gone: the fraction-plus-screen scheme above replaces them. That also drops the strip's `yOffset` menu-bar nudge; anchored placements centre in the menu bar row.

### Fixed
- Auto space names now use the same window rules as the HUD, so helper windows yabai lists on a space (for example Plexamp) no longer name it. Windows the HUD only draws with Extra Windows show up in names only when that setting is on.
- Thumbnail cells now render on the native spaces glass, with the corner radius following the spaces settings. The space capture draws above the glass background.
- Switching the cell style to thumbnails no longer prompts for Screen Recording, or opens its System Settings pane, when the permission is already granted. Users who have not granted it still get the request and the pane.
- Yabai signal registration now verifies that yabai's signal table holds the `spacemap_space_changed` signal after the adds, and retries the remove-then-add pass with a bounded backoff (6 attempts over about 30 s) when the daemon is not ready yet. A daemon that has just restarted accepts a signal add and silently keeps nothing; Spacemap used to give up on the first silent failure, which froze the strip until the next restart.
- The glyph strip no longer freezes after yabai restarts while Spacemap is open. Spacemap notices the new yabai daemon, registers its signals again, and repaints the strip, so space changes highlight again without restarting Spacemap. The strip also repaints when a space change opens the HUD, and it keeps its last good frame while yabai is down instead of showing a lone add button.
- A theme editor field that is not a six-digit hex value now turns red and blocks Save, instead of silently saving that colour as black while the other fields saved normally.
- Saving Settings no longer duplicates a HUD key binding when a legacy `[behavior]` scalar key is the same key as an existing `[hudKeys]` entry for that command. The folded map keeps one binding, so the HUD key editor no longer shows the same shortcut twice.
- Dragging the HUD past a screen edge no longer resets its position to Center on the next open: the saved fraction is clamped to 0...1 instead of storing an out-of-range value the config loader rejects.
- A glyph strip straddling two displays now saves the display it covers most, so releasing it after a cross-display drag no longer makes it jump back to the other display.
- A hand-edited `[appearance]` value below its allowed range now resolves to the lower bound instead of the default, so a negative `spacesCornerRadius` renders square corners instead of snapping back to 4.
- HUD key editors no longer repeat the first action's rows in Settings when several actions have bindings. Each editor keeps its rows in one container instead of sharing row identities with its siblings.
- The menu-bar glyph strip now resolves a click against the pointer position instead of the cached hover segment, so a refresh that reflows the strip no longer makes the first click focus the old segment. Clicks also keep the command captured at press time, and a rebuilt status item drops any in-flight press and its global mouse monitor. A press whose release never arrives finishes once the physical button is up, and a tiny pointer wobble that crosses the drag threshold without reaching another space still runs the click.
- Menu-bar strip clicks now hit-test the physical pointer, because status-item events can deliver the item's center as the click point and repeatedly focus the same space. The command is still captured at press, so a refresh cannot retarget it. Clicks without a draggable run finish on the local release; drag-capable runs finish on the real release through the global monitor. Drags still start only from a space number or app icon.
- The menu-bar glyph strip now clears a frozen press and hover highlight after sleep without rebuilding the status item, so the first click after wake lands normally. Hover is reconciled against the physical pointer while a highlight is visible, so a missed exit or menu-bar reflow cannot leave a space highlighted.
- The menu-bar glyph strip now disappears for the visibility hotkey, fullscreen hiding, and when the strip is disabled. Hover and drop hit tests require the pointer inside the item, the add button works in menu-bar mode, and a drop keeps the space it targeted if a refresh reorders segments mid-drag.
- Font updates that need a restart now use the same detached relaunch helper as the Restart menu item. A failed helper launch leaves the app running instead of quitting without a replacement.
- A theme name that has no matching theme file is no longer treated as a broken value. The HUD still falls back to the default look, but config.toml keeps the name, so a pending catalog download, a removed custom theme, or a build without bundled themes can no longer silently reset the theme.
- Settings > Appearance no longer drops a Glass Style change: the picker now saves on change like its siblings, instead of only when another control was touched.
- The yabai binary trust check no longer hangs when `codesign` wedges: it shares the 10 s command timeout and reports the binary as unverifiable instead of blocking the check forever.
- The Move to Applications signature check and the MRU prompts now run their child processes (`codesign --verify`, `defaults read`, `defaults write`, `killall Dock`) through the shared `ProcessRunner` with a 10 s timeout, so a wedged child no longer blocks the move or the MRU check. Commands, arguments, output handling, and failure behavior are unchanged.

## [2.0.0] - 2026-11-16

### Added
- Bundle 20 popular iTerm2 themes and add a floating Theme Library with color previews, search, one-click install/remove, and Apply. The remaining catalog is fetched from the `spacemap-themes` index, cached, and refreshed once a day; bundled themes stay read-only.
- A locked glyph strip can reorder spaces by dragging a space number onto another segment, or move an app by dragging its icon onto a segment or a visible HUD cell. Dedupe moves every window of the app; one-icon-per-window mode moves only the dragged window. Hovering a segment highlights it and eases its content up briefly. Drop destinations highlight only the segment or HUD cell directly under the pointer, so the highlight matches the cursor and gaps clear it. Display separators and the add button are never drop targets, a space deleted mid-drag cancels the swap, the dragged space is not offered as its own HUD target, and the HUD and strip repaint again as yabai applies the reorder. On macOS 27.2 upstream yabai cannot move spaces, so Spacemap swaps their window contents instead; empty spaces and Mission Control order stay unchanged until a patched yabai is installed.
- Glyph strip `[glyphStrip] autoResizeMaxLength` (default 0, off): target width or height. Icon, number, and spacing sizes grow when there is spare room and shrink when over the target, with an 8pt legibility floor.
- Glyph strip padding can be locked to one value for all sides (default) or split into horizontal and vertical values. `padding`/`lockPadding` and `horizontalPadding`/`verticalPadding` control it, and separate vertical padding now insets horizontal strips too.
- Glyph strip `[glyphStrip] displayMode` (`floating` default or `menuBarItem`) places the strip in the menu bar instead of a floating panel. Menu-bar mode keeps contents, clicks, hover and space/app drags, but drops shape, glass, free placement and vertical layouts. General > Menu Bar now holds both the Spacemap menu-bar controls and the glyph-strip menu-bar toggle, and both items can be visible at once.

- Custom glyph-strip placement now uses the usable screen area (menu bar and Dock excluded) and also gives way to edge-anchored accessory windows such as third-party docks. A vertical strip that runs out of height wraps space blocks into extra columns instead of drawing off screen.
- HUD entrance styles: `fade`, slide from each screen edge, or scale, chosen with `hudEntranceStyle` and timed by `hudAnimationStyle`. Space cells now animate on insert and animate a slight scale on the drop target; the glyph strip fades in and out with the same motion setting.
- Glyph strip layout letters now follow the HUD: `showBSPLayoutBadge`, `showStackLayoutBadge`, `showFloatLayoutBadge` (default true) and bsp shows `b`. Vertical strips gain `verticalPadding` (default 4).
- Permissions page offers a small drag helper: drag the Spacemap icon into the Accessibility or Screen Recording list. It opens with a permission request and closes after an accepted drop.
- Typing a space number now jumps as soon as the digits can only mean one space instead of always waiting for the 0.3s timeout. A valid jump shows its number briefly while the HUD moves; a number that does not exist shows in the drop-target colour with a strike for 0.6s. A repeated digit replaces the entry instead of appending, so mashing 4 never shows 44, and the readout no longer re-renders the grid.
- Settings sidebar groups now expand into subsections, like IINA. The open group follows the pane as it scrolls, and clicking a subsection jumps straight to it.
- About → Software Used now credits sketchybar-app-font and Julian Windeck's liquid-glass project, with links to each source and license.
- `[appearance] backgroundStyle` (`glass` default / `solid`) plus `[appearance] glassStyle` (`clear` / `regular` / `tinted`, default `regular`): configurable HUD background. Clear is the light native material, Regular the frosted one, and Tinted draws the theme accent over `glassTintedMaterial` (`clear` or `regular`). Solid fills with the theme background color; at zero it is fully transparent. The old `opaque` and `frosted` names are not aliased; an existing config must use `regular`.
- `[appearance] hudCornerRadius` (default `10`): rounds the outside edge of the whole HUD panel without changing the space cells.
- Per-style HUD opacities (`glassClearOpacity`, `glassRegularOpacity`, `glassTintedOpacity`, `solidOpacity`) with `matchBackgroundOpacity` to link all styles to `backgroundAlpha`. Each style otherwise keeps its own remembered value.
- The glyph strip can now either keep its own complete appearance or `matchHUDAppearance`, copying the HUD's material, glass style, finish, opacity, and theme. Its own per-style opacities (`glassClearOpacity`, `glassRegularOpacity`, `glassTintedOpacity`, `solidOpacity`) are separate by default, with an optional shared `backgroundOpacity`.
- Glyph strip `hideInFullscreen` (default `false`): hides the strip while the focused space has a native-fullscreen window and brings it back on exit. yabai reports the flag per space, so a fullscreen window on another space does not hide it. Accessibility and window-size checks cover the case where yabai cannot tell.
- `[grid] showSpaceLayout` (default `false`): layout letter next to the space index (`f` float / `s` stack / `b` bsp; bsp is bare in the glyph strip). Requires `showSpaceNumbers`.
- Glyph strip `[glyphStrip] position = "custom"` now places the strip anywhere on the screen, not just the menu bar row, and `orientation = "vertical"` stacks one space per row for a side-of-screen strip. `verticalLayout = "stacked"` stacks each space's icons underneath its number. `lockPosition = true` pins a custom strip against drags; it is off by default. Dragging the strip saves the new offsets; the offset steppers are gone from Settings.
- HUD layout letters can be hidden per layout type (`showBSPLayoutBadge`, `showStackLayoutBadge`, `showFloatLayoutBadge`, all on by default). Only shown when Space Layout is on; hiding a letter leaves the badge blank but the space keeps its layout.
- Deleting the focused space now returns to the space before it instead of yabai's fallback to the first space.
- The Settings sidebar splits Behavior into Hotkeys, HUD, Navigation, Window Drop, HUD Feedback, Menu Bar, and Updates, so each group is one click away.
- HUD text colour override in Appearance. Leave it empty to follow the theme, or set a hex colour when a dark theme makes space numbers and names hard to read.
- Missing-space cells now use a clearer dashed outline: thicker line, wider dashes and stronger colour.
- The glyph strip now repaints on the leading edge of a change instead of waiting out the full debounce, reuses the parsed app-font face across refreshes, and keeps burst coalescing so space or window changes stay responsive without extra yabai queries.
- Custom themes can live in `.toml` files in `~/.config/spacemap/themes` (quoted hex values and `[colors]` sections), and Appearance gained a Theme Editor that clones the selected theme, edits any colour by picker or typed hex, and saves a TOML file. Saving an existing theme writes a separate `(Edited)` copy, so the original stays untouched; saving that copy updates it. Saving selects the theme; external file edits reload with the theme list.
- HUD motion is configurable through `[behavior] hudAnimationsEnabled` (default `true`) and `hudAnimationStyle` (`natural`, `springy`, `fast`). It fades the panel and animates cell focus, add, and delete changes. Turning it off makes every change instant.
- Thumbnails now draw the desktop wallpaper beneath the window captures, and off-screen windows are queried so spaces that are not visible still show their windows.

### Changed
- Removed the old hardcoded theme set and its first-run `.smthemes` seeding. The theme list now comes only from the 20 bundled iTerm2 themes and themes installed from the Theme Library. An existing `theme` name that no longer exists falls back to the default until another theme is chosen.
- Settings now groups by workflow: **General**, **Spaces**, **HUD**, **Glyph Strip**, **Hotkeys**, and **Advanced**. Space names and profiles sit under Spaces, and hotkeys have their own sidebar section instead of living under Behavior.
- Hotkeys gained a **HUD** subsection with configurable **Move Space Left** and **Move Space Right**, **New Space**, **Delete Space**, and **Cycle Layout** actions. They follow the Space Drag Action mode while the HUD is open.
- Settings shortcut recorders use native-looking keycaps: each modifier and key draws as its own small key, the field shows a focus ring while recording, and an unset shortcut reads “Not Set”.
- The app no longer bundles sketchybar-app-font. It downloads the current release on first launch, then checks daily under the automatic update mode; manual checks remain available. Font updates default to automatic, and replacing an already-loaded face restarts Spacemap because CoreText caches it by PostScript name.
- Memory trim: the window-space poll runs every second instead of every half second, the icon cache keeps 64 icons instead of 200, and hidden HUD thumbnail frames are dropped after 30 seconds unless the HUD reopens.
- Background Opacity now applies to every HUD background: glass uses it as the effect's own opacity, the way macOS menu-bar overlays do, and solid uses it as a plain see-through fill with no blur. Opacity is remembered per style unless “Use Same Opacity for All Styles” is on. Glass styles clamp to a floor so the lowest setting still shows glass (clear 35%, regular 40%, tinted 45%); solid may fade to zero.
- The HUD and glyph strip no longer offer a separate transparent style. Solid at zero opacity is the same result, so `transparent` in an existing config loads as `solid` with its old opacity.
- The glyph strip gains the same glass sub-types (`clear` / `regular` / `tinted` via `[glyphStrip] glassStyle`) and applies opacity to both solid and liquid-glass backdrops. The continuous `glassAmount` slider and `useThemeTint` toggle are replaced by the sub-type picker; both old keys still decode onto the closest sub-type. Opacities are per style unless linked, and the strip can match the HUD appearance instead of using its own.
- The Makefile follows the shared build vocabulary now: `make` prints the list of targets, and the targets are `help`, `build`, `test`, `app`, `app-arm`, `app-intel`, `app-universal`, `dmg`, `dmg-arm`, `dmg-intel`, `dmg-universal`, `release-artifacts`, `release` and `clean`. The old names `app-arm64`, `app-x86_64`, `dmg-arm64` and `dmg-x86_64` still work.
- `make release VERSION=x.y.z` no longer pushes. It writes the VERSION file and the Info.plist, commits them, tags `v<x.y.z>` locally and prints the command that pushes the commit and the tag. The push is the release, and it belongs to the person who runs the target.
- The release workflow no longer signs with a Developer ID identity and no longer notarizes, so every published build is ad-hoc signed. The published builds were already ad-hoc, because the Developer ID and notarization secrets were never set.
- The release workflow no longer writes a cask into the Homebrew tap. The consolidated `wiggly-sheets/homebrew-tap` renders its own cask from a template and follows the latest stable release, so a release needs no manual copy.
- The release notes now come from the section of `CHANGELOG.md` for the released version. A version without a section fails the release.
- `[behavior] showHUDInteractionFeedback` (default `true`): hide the typed-number readout and action notices over the HUD. Every action still runs; only the overlays disappear.
- `[behavior] spaceDropMode` (default `content`): choose whether dragging a space swaps window contents or moves the spaces themselves. Swap Contents works with any yabai build; Move Spaces needs space-move support.
- `[behavior] spaceDragFocus` (default `stay`) and `windowDragFocus` (default `destination`): choose whether focus stays, follows the drop, or returns to the original space after rearranging spaces or moving an app icon.
- HUD text font and size can be chosen with the native macOS font panel; the space-number size scales names and badges. Reset returns to the system font.
- The HUD icon strip can use a different icon source from hybrid and icon cells, through `hudIconStripSeparate` and `hudIconStripSource`; both default to following `hudIconSource`.
- HUD app icons can use sketchybar-app-font glyphs instead of native macOS images. The setting applies to cell icon grids, hybrid cells and the icon strip.
- Drag app icons in the HUD itself, not only in the glyph strip. A deduped app icon moves every window of that app; one-icon-per-window mode moves only the dragged window.
- HUD and glyph strip animate content arriving and leaving after a drop or reorder: HUD icons scale and fade into their new cell, and only the strip segments whose content changed pop in with a short stagger.
- `[behavior] presence` (`dock`, `menuBar`, `both`, `none`; default `menuBar`) replaces `hideMenuBarIcon` and adds the Dock as a place to show Spacemap. The menu-bar display pickers appear whenever the menu bar is included. Legacy `hideMenuBarIcon` still loads.
- `[grid] showThumbnailWallpaper` (default `true`): draw the desktop wallpaper behind thumbnail cells, or leave it transparent.
- The Advanced pane now reports Accessibility and Screen Recording status with request buttons and deep links into the matching System Settings panes. Thumbnail cells request Screen Recording the first time they are selected, and the app asks on launch when thumbnails are already configured.

### Fixed
- Clicking the menu-bar glyph strip targets the visibly hovered segment, even if the status item reflows before release. A drag that moves past the threshold is no longer treated as a click, so it cannot focus the wrong space on mouse-up.
- Dragging from the menu-bar glyph strip now survives the status item's own early mouse-up. The gesture finishes on the real release, so space reorders and app moves reach their destination.
- After a sketchybar-app-font update, Spacemap restarts when the strip had already loaded a face. CoreText pins the old face by PostScript name, so an in-place swap drew the previous release's glyph shapes.
- The HUD and glyph strip now notice a window moving to another space. yabai emits no signal for `window --space`, so a lightweight window-to-space fingerprint is polled twice a second and triggers a refresh on change.
- Permission checks no longer run on the main thread. TCC can stall while Spacemap is removed from Device Control & Access; the probe times out and tears its event taps down instead of freezing every click and key. Event taps are disabled before their run-loop source is detached, and a revoked HUD tap relaunches Spacemap so the WindowServer always releases the old tap.
- The HUD no longer swallows every key while visible. It captures only key presses it acts on, so a stale or revoked Accessibility tap cannot lock out the keyboard.
- A glyph strip can be dragged to any screen edge again; the safe area now only decides when a tall strip wraps, not where the pointer may place it.
- Auto-resize stops at an 8pt glyph floor instead of collapsing, so a short Maximum Length cannot make the strip unreadable.
- Thumbnail cells now render with every space style. A native `NSGlassEffectView` inside a SwiftUI cell drew above the window capture and hid it, so thumbnail cells use SwiftUI glass and keep the capture visible.
- Screen Recording requests now open the System Settings pane when macOS will not show its prompt again, and Advanced offers a Relaunch button, because the grant only applies to a new process.
- The placement picker's footnote now describes each option accurately, including Neither, and notes that Settings and About still show a Dock icon while open.
- Tinted glass now carries the theme's accent colour through `NSGlassEffectView.tintColor` instead of tinting with the background colour. The tint sits on `glassTintedMaterial`, which is `clear` by default; the old fixed regular glass is no longer forced.
- The HUD's Liquid Glass now applies a private `NSGlassEffectView._variant` finish. Every style offers the full range 0...21 through `glassClearVariant` / `glassRegularVariant` / `glassTintedVariant` (defaults 11 / 5 / 2), with no curated names or hidden subsets. Opacity still applies on top. The glyph strip has the same three keys per style; `matchHUDAppearance` copies them.
- Glass opacity is no longer painted as a fill behind or over the effect. Liquid Glass samples the window backdrop, not sibling views, so a fill beneath it was invisible, and a fill above it washed the material out. The effect's own opacity now carries the value on both the HUD and the glyph strip.
- The glyph strip's glass now sits below the glyphs instead of hosting them as `contentView`, so its opacity and tint cannot fade the icons.
- The HUD's Liquid Glass now renders from an AppKit sibling below the SwiftUI grid, the same arrangement the Settings window and glyph strip use. A glass view nested in a SwiftUI `.background` only sampled the cells above it, so the panel around them stayed flat. The SwiftUI background draws only the border while native glass is active; the material comes from the selected style plus `glassTintedMaterial`. The effect's own opacity carries the slider value.
- The private glass finish is probed with `responds(to:)` and read back after setting, inside the 0…21 range AppKit accepts; when it is missing or does not stick, the view keeps its public style.
- Sbar glyphs now draw with the face from the same font file whose metadata supplied the codepoints. A newer user-installed font and the bundled font share one family name, so a family lookup could paint a different release's glyph for the same codepoint.
- Clear and regular use distinct fallback materials on pre-macOS 26 and under Reduce Transparency, where they used to be identical.
- The strip's neutral glass scrim follows the theme's light/dark background instead of the app appearance, so it matches the HUD for light themes on a dark system.
- The strip's solid fill uses the HUD's `background` role while `matchHUDAppearance` is on, and its own `cellBg` otherwise.
- The strip's hover highlight is no longer clipped 2pt short inside native glass.
- Reduce Transparency changes re-apply the strip and HUD backgrounds without waiting for the next refresh.
- A glass sub-type change rebuilds `NSGlassEffectView`, which caches its effect and does not repaint on `needsDisplay` alone.
- Selecting the strip's “Under Numbers” vertical layout no longer crashes: the stacked height no longer recurses through `contentHeight`.
- App-font glyphs stack centred under their space number. Centring now uses the glyph ink bounds rather than the advance box, whose asymmetric bearings left the visible glyph off-centre; native icons keep advance centring.
- The Notch Margin setting only appears for `leftOfNotch` and `rightOfNotch`, where it applies.
- `iconSpacing` now also sets the gap between stacked icon lines, and `indexPadding` separates the number from the first stacked icon, so vertical and horizontal layouts each read their spacing keys.
- Align HUD drag-and-drop hit rectangles with the grid instead of shifting every target down one row.
- Keep `recent` focus, space creation, and other yabai actions off the main thread.
