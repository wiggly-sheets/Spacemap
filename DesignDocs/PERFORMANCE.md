# Performance

Budgets are the target for a release build on the reference Mac (Apple Silicon, one 2560x1664-point Retina display). Measure before changing anything.

| Path | Budget |
| --- | --- |
| Warm HUD show (already rendered once) | < 60 ms |
| Cold HUD show (first since launch) | < 150 ms |
| Refresh after a space or window change | < 40 ms |
| Idle CPU, HUD hidden | < 0.5% |
| Resident memory, HUD hidden | < 120 MB |

## Measuring

1. Launch a release build with `launchctl setenv SPACEMAP_PERF 1` set first, so HUD marks are emitted.
2. Show and hide the HUD a few times, and change spaces.
3. Run `scripts/perf.sh 20` and record average CPU, peak RSS, and the marks below.

Marks come from `PerfLog` and appear as `spacemap/perf: <name> +<delta>ms (<since launch>ms)`.

- `hud-render` — a state render starts.
- `hud-frames` — cell frames are computed and handed to input and dragging.
- `hud-present` — a panel is presented.

Clear `launchctl unsetenv SPACEMAP_PERF` afterwards.

## Recorded results

Add a row per measurement run; do not edit old rows. Warm show is render, present and frames after the panel exists. Cold show includes the first snapshot and SwiftUI build. Refresh excludes the yabai query, which dominates when a snapshot is stale: 55 ms to 1.3 s on this machine, an external process cost Spacemap cannot remove.

| Date | Build | Warm show | Cold show | Refresh | Idle CPU | RSS |
| --- | --- | --- | --- | --- | --- | --- |
| 2026-12-05 | 2.4.0+perf | ~1 ms | ~620 ms | 0.3–9 ms, plus 55–1300 ms grid snapshot | 0.1–0.4% | ~80 MB |
