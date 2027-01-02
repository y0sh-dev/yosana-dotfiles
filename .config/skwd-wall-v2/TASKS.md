# skwd-wall-v2 Tasks

Tracking presets, upstream quirks, and integration follow-ups for `skwd-wall-v2`.
Live `~/.config/skwd-wall-v2/config.json` stays untracked (mode `0600`) because online-source API keys are stored inside it; keep sanitized defaults in `config.example.json`.

## Done
- [x] Replace `awww` + `wpg` with `skwd-walld` + `skwd-helm watch` → `on_wallpaper_changed.sh` → `matugen`
- [x] Install `skwd-lens-bin` for local semantic search
- [x] Disable Hyprland layer animations on `skwd-paper.*` and `skwd-wall.*` (`no_anim = true` in `hypr/hyprlua/windowrule.lua`)
- [x] Disable built-in `skwd-iris` duplicate theme engine (`theme.policy/backend: "off"`)
- [x] First complete preset: `slices` (`912x513`, `sliceWidth: 106`, `visibleCount: 9`, `sliceSpacing: 10`, `cornerAll: 26`, `sliceShadows: false`, `skewOffset: 0`, `sliceParallax: true`, `filterBarVisibility: "hover"`, `arrange`/`swatch` hidden, `launch.animation: "zoom"`, `transition.shader: "colour-distance"`, `durationMs: 900`)
- [x] Second complete preset: `depth` (`354x496`, `depthCount: 9`, `depthSpacingPx: 276`, `depthFalloffFactor: 0.2`, `depthCorners: 0`, `depthShadows: false`, `depthSkew: 0`, `transition.shader: "directional"`), separated cleanly from `slices` in `savedLayouts`
- [x] Third complete preset: `sandy` (`sandySwapStyle: "saltation"`, `sandySpacing: 12`, `sandySkew: 40`, `sandyDuration: 650`, `cornerAll: 0`, `visibleCount: 21`, `sliceShadows: false`, `transition.shader: "sand-donut"`)
- [x] Fourth complete preset: `hex` (`hexShape: "hexagon"`, `hexCurve: "arc"`, `hexParallax: true`)
- [x] Fix `hyprlock` clock (`$TIME`) and unify `matugen` colors in `set_hyprlock.sh`; run `skwd-helm watch` via user systemd service (`skwd-helm-watch.service`)
- [x] Switch `ControlCenterService.qml` wallpaper launcher to `skwd-wall-v2` and retire legacy `wallpaper_start.sh` / `wallpaper_selector_pv.sh`
- [x] Fix live `mode` switching (removed 4 unsupported keys from `pickerLayouts.outputs`: `hexParallax`, `sliceParallax`, `sliceWobble`, `launch.animation`)
- [x] Patch `sandy` `saltation` stream height (`shaders/sandy.wgsl:L228` `ground` -> `u.center.y`) via `~/Documents/Projects/Trialspace/skwd-wall-patch/patches/0001-sandy-saltation-center-y.patch`; installed to `/usr/local/bin/skwd-wall-v2`
- [x] Patch `0002-cycle-favorite-modes-only.patch` (`m`/`Shift+m` cycles slices, depth, sandy, hex only)
- [x] Patch `0003-sandy-top-bar-and-square-corners.patch` (`sandy` bar at top with `y_adj -80.0` and always-square strip corners)

## In Progress / Backlog
- [x] **Upstream quirk — `slices` startup centering shift**: On open, `slices` briefly appears shifted slightly right and springs to center via `position_slice_camera` / `aim_camera` (`src/app/scene/core/view_slices.rs`). No config key exists; patch & rebuild upstream if it remains distracting. **Skipped (no longer needed).**
- [ ] **Remaining picker presets** (tune one axis at a time, aligned with `quickshell/docs/design-axis.md`):
  - [x] `depth`
  - [ ] `hand` (skipped for now)
  - [x] `sandy`
  - [x] `hex`
  - [ ] `wall` (skipped for now)
  - [ ] `collection` (skipped for now)
- [x] **Motion polish**: Revisit `motion.{fastMs,standardMs,slowMs}`, `filterSwapSpeed`, and `sand` transition preset (`durationMs >= 4000`). Crisp preset: `fastMs: 165`, `standardMs: 220`, `slowMs: 320`, `filterSwapSpeed: fast`, `launchSpeed: fast`.
- [ ] **Online sources & Steam Workshop**:
  - [x] Tested `wallhaven` (`showApplyButton: true`), `bing`, and `skwd-lens` semantic search (downloads via Ctrl+D work; semantic index updated by daemon)
  - [x] Choose Wallpaper Engine backend: `steamcmd` + Steam Web API key (recommended) vs `skwd-deck-steamworks` + Steam Client (using `steamcmd`; credentials stay in untracked `config.json`)
- [x] **Optional cleanup**: Removed legacy `hypr/conf.d/{autostart,keybindings}.conf` and `quickshell/PALETTE_GUIDE.md`; `quickshell/docs/design-axis.md` is the design SSOT.
- [x] **Host package uninstall (human-only)**: `sudo pacman -Rns swaync wpgtk python-pywal awww` (already not installed)
- [x] **Lock screen refresh (optional)**: Explore Quickshell `WlSessionLock` replacement for `hyprlock` later. Replaced by Quickshell WlSessionLock diagonal Bento LockScreen (hyprlock.conf kept as fallback).
