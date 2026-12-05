# Architecture

Spacemap is one SwiftPM executable target, `Spacemap`, built from `Sources/spacemap`. Files are grouped by domain; SwiftPM compiles the tree recursively, so a new file only needs to sit in the right folder.

## Folders

| Folder | Owns |
| --- | --- |
| `App/` | Launch lifecycle, menu bar presence, CLI and deep links, app-level services, first-run setup entry points |
| `HUD/` | HUD panel and window, rendering, input, navigation, clicks, trackpad gestures, grid layout, cells |
| `Yabai/` | The yabai client, its command extensions, models, snapshot cache, space pins and focus targets |
| `Config/` | Config model, TOML parser and writer, schema fields, presets, stores |
| `Settings/` | Every Settings pane, sidebar, draft bindings, onboarding, permission help views |
| `Glass/` | Glass views, finishes, tint strength, themes |
| `Thumbnails/` | ScreenCaptureKit capture, compositing, thumbnail stores and caches |
| `GlyphStrip/` | Menu bar glyph strip layout, panel, input, preview |
| `System/` | Permissions, hotkeys and event taps, sockets, version and update plumbing |

No Swift file sits at the target root. Assets (`AppIcon.icns`, `Resources/`, `Themes/`) stay there because `Package.swift` lists them by name.

## Invariants

- **Config round-trips exactly.** `Tests/spacemapTests/Fixtures/config-golden.toml` is the written format: the encoder must reproduce it and the loader must return it unchanged. `ConfigGoldenRoundTripTests` guards this. New settings need a model property, a schema field, a writer line, a decoder path, docs and a test.
- **Yabai is queried through one client.** `YabaiClientImpl` caches snapshots for 0.3 s, coalesces concurrent fetches and invalidates after mutations. Do not spawn `yabai` from anywhere else.
- **HUD rendering goes through `HUDDisplay.render(state:)`.** It renders, then publishes cell frames once; input, dragging and clicks read those frames. Do not compute frames again per feature.
- **Presentation needs a real show.** `allowsPresentation` is true only between `HUDPresenter.show` and hide; launch prewarm and late icon callbacks render without ordering a panel on screen.
- **Large images are bounded by lifetime, not one rule.** HUD thumbnails are dropped shortly after hide, glyph-strip previews are released the moment the card closes, and desktop wallpapers expire after 30 s with at most two entries. Pick a lifetime when adding a cache; do not assume a shared policy.
- **Files stay under 500 lines.** `SourceSizeTests` enforces it; split with an extension file named `Type+Concern.swift`.
- **Feature parity is the bar for refactors.** The UI, config keys and outputs must not change.

## Where to change things

- Add a setting: `Config/ConfigurationModels+*` property and default, `Config/ConfigSchema+*Fields`, encoder/decoder if table-shaped, `Settings/` control with help, `DesignDocs/REFERENCE.md` and `DEVELOPER.md` rows, CHANGELOG bullet, round-trip test.
- Add a HUD action: `HUD/ConfigurationModels+Keys.swift` command enum, `HUDInput` dispatch, `HUDWindowController.perform`, Settings HUD Keys editor appears automatically.
- Add a yabai operation: protocol method in `Yabai/YabaiService.swift`, implementation in a `YabaiClientImpl+*` extension queued on `focusQueue`, a no-op counter on `MockYabaiService`.
- Change HUD look: `HUD/HUDDisplay+Render.swift` builds state; `Glass/` supplies finishes and tint.
- Debug performance: launch with `SPACEMAP_PERF=1`, run `scripts/perf.sh`, compare against `DesignDocs/PERFORMANCE.md`.

## Testing

`swift test` runs everything; `./scripts/changelog.sh check` validates the changelog. Tests live in `Tests/spacemapTests` (flat, named after the type under test). Prefer behavior tests over view snapshots; the app has no Xcode project and no snapshot harness.

## Entry points

Follow one of these when tracing a feature instead of grepping for a menu title.

| Flow | Path |
| --- | --- |
| Hotkey to HUD shown | `System/HotkeyMonitor` -> `HUDWindowController.toggle` -> `HUDPresenter.show` -> `HUDDisplay.render` |
| HUD show to first pixel | `HUDPresenter.show` -> `updateState` -> `HUDDisplay+Render.render` -> `makeGridView` -> `HUDDisplay+Presentation.present` |
| Config file changed | `HUDWindowController.show` -> `reloadConfigIfChanged` (mtime) -> `reloadConfig` -> pin rules, theme, input, display |
| Space cell clicked | `HUDDisplay+Clicks.handleCellClickEvent` -> `handleCellClick` -> `YabaiService` |
| Search typed | `HUDInput+Keyboard.handleHUDKeyDown` -> `HUDInput+LetterEntry` -> `HUDInput+WindowSearch` -> `focusWindow` |
| Glyph strip clicked | `GlyphStripView.mouseDown` / `rightMouseDown` -> `GlyphStripPanelController.handle` |
| CLI or URL | `App/CLI.perform` or `App/DeepLinkService.handleDeepLink` -> the same services |

## Failure signatures

- **Many HUD visibility tests fail, none of them real.** Mission Control or app exposé is open; its shield window makes `HUDPresenter.show` return early. Close it or check `CGWindowList` for `ExposeShieldWindow`. `HUDPresenterTests` already injects `isMissionControlActive = { false }`.
- **`make test` exits 0 with failures.** Do not trust the exit code alone. Grep the `Executed` line or run `scripts/check.sh`, which fails on any reported failure.
- **CLI cannot reach the app after `make dev2`.** Installing a new binary revokes Accessibility. Until it is granted, the yabai-trust alert blocks the socket, so `--trigger` and `--status --json` fail with "Failed to connect".
- **Glass screenshots are black.** `screencapture -l <windowid>` flattens transparency. Capture the screen region with `-R x,y,w,h` instead.
- **Changelog check fails after a release.** Post-release edits anchored on `### Added` can land inside the released section. Anchor on a unique bullet and confirm `[Unreleased]` gained the line.
- **Push rejected after a release.** The appcast bot commits to `main`; `git pull --rebase` then push.
- **Wrong GitHub repository.** `gh` defaults to the upstream fork here; pass `-R wiggly-sheets/Spacemap`.

## Dev loop

- `scripts/check.sh` is the one gate: release build, changelog check, full test suite, and a failure scan.
- `make dev2` installs and reopens. Expect to re-grant Accessibility every time; tell the user, do not treat the modal as a bug.
- Config changes are picked up by the running app when the HUD next shows (mtime check), so glass and layout tweaks need no rebuild.
- `SPACEMAP_PERF=1` plus `scripts/perf.sh` measures the HUD; marks are written to `$TMPDIR/spacemap-perf.log` because `log show` misses them on macOS 27.

## Decision log

- **Yabai rules are applied at runtime, never written to `.yabairc`.** Spacemap owns `spacemap-pin-` labelled rules, re-adds them on launch, config change and yabai restart, and never edits or appends to anyone's shell config.
- **One action vocabulary for CLI, URL scheme and Shortcuts.** `CLI` and `DeepLink` map to the same actions so they cannot drift. Shortcuts metadata is generated by `appintentsmetadataprocessor` in the Makefile; there is no Xcode project.
- **Universal app, per-architecture disk images.** Sparkle updates from the universal zip; the Homebrew tap downloads `arm64` and `x86_64` DMGs. No universal DMG.
- **HUD entrances scale drawn content, not the window frame.** Frame animation raced SwiftUI layout and produced clipping; see `HUDDisplay+Presentation`.
- **Space names are typed only inside search.** Bare letters stay command keys, so `w` still deletes a space.
- **Spaces above 16 use yabai's undocumented limit bypass.** The UI allows up to 32 but warns in red, because a macOS update can break that path.
- **No SwiftPM module split.** App Intents metadata depends on the lowercase `spacemap` module name and the Makefile paths; domain folders give the navigation without that breakage.
