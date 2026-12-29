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

## In Progress / Backlog
- [ ] **Upstream quirk — `slices` startup centering shift**: On open, `slices` briefly appears shifted slightly right and springs to center via `position_slice_camera` / `aim_camera` (`src/app/scene/core/view_slices.rs`). No config key exists; patch & rebuild upstream if it remains distracting.
- [ ] **Upstream quirk — live `mode` switching stuck on `depth` (`v1.0.0-beta.29`)**: `m`/`Shift+m` and `skwd-helm ui mode <mode>` (`ui_command.rs:603` -> `settings::set_view_mode` at `settings.rs:3130`) report `sent:` but do not transition out of `depth` (even after removing `displayMode` from `pickerLayouts.outputs`, and `keys` resets to empty `""` when using Reset to Defaults). Switching `displayMode` in `config.json` and relaunching works. Either patch/rebuild upstream alongside the `slices` camera fix, or add a small restart-wrapper script later.
- [ ] **Upstream quirk — `sandy` `saltation` stream height hardcoded**: `shaders/sandy.wgsl:310-311` pins `style == 6u` (`saltation`) exit Y to `ground`. Patch `ground` -> `u.center.y` alongside the other upstream patches to flow through the hero center.
- [ ] **Remaining picker presets** (tune one axis at a time, aligned with `quickshell/docs/design-axis.md`):
  - [x] `depth`
  - [ ] `hand` (skipped for now)
  - [x] `sandy`
  - [x] `hex`
  - [ ] `wall` (skipped for now)
  - [ ] `collection` (skipped for now)
- [ ] **Motion polish**: Revisit `motion.{fastMs,standardMs,slowMs}`, `filterSwapSpeed`, and `sand` transition preset (`durationMs >= 4000`).
- [ ] **Online sources & Steam Workshop**:
  - [x] Tested `wallhaven` (`showApplyButton: true`), `bing`, and `skwd-lens` semantic search (downloads via Ctrl+D work; semantic index updated by daemon)
  - [x] Choose Wallpaper Engine backend: `steamcmd` + Steam Web API key (recommended) vs `skwd-deck-steamworks` + Steam Client (using `steamcmd`; credentials stay in untracked `config.json`)
- [x] **Optional cleanup**: Removed legacy `hypr/conf.d/{autostart,keybindings}.conf` and `quickshell/PALETTE_GUIDE.md`; `quickshell/docs/design-axis.md` is the design SSOT.
- [ ] **Host package uninstall (human-only)**: `sudo pacman -Rns swaync wpgtk python-pywal awww`
- [ ] **Lock screen refresh (optional)**: Explore Quickshell `WlSessionLock` replacement for `hyprlock` later.
