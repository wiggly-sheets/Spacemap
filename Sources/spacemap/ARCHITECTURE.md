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
- **Large images are bounded.** Thumbnail, preview and desktop caches cap by entry count and expire; keep it that way when adding caches.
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
