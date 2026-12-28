# Quickshell Rice Development Tasks & Roadmap

> Local-only task tracker. Ignored by yadm via `repo.git/info/exclude`; not committed.

---

## 1. Surface / Aesthetic Invariants

- **Concept**: Quiet, dystopian late-night infrastructure (`侘び寂び` / engineered stillness).
- **Matte Graphite Ladder** (pure neutral, opaque):
  `cardInset #0f0f0f` < `panelBg #121212` < `panelBgSoft #161616` < `cardBg #1d1d1d` < `cardBgHover #2f2f2f` < `cardBgPressed #383838`
- **Borderless monoliths**: `border.width: 0` everywhere; separation via tonal steps, not outlines.
- **Typography**: `12px` minimum font floor (except explicit compact exceptions already documented).
- **Reference**: `docs/design-axis.md` is the design SSOT; legacy `PALETTE_GUIDE.md` has been removed.
- **Power Grid Sync**: wallpaper change triggers `120ms` dim → dark → `500ms` restored illumination across all widgets.

---

## 2. Completed Milestones

### Core shell
- [x] **5-Island TopBar** (`layers/TopBar.qml`): Arch logo (wired to telemetry), workspaces, centered clock, menu shortcut (wired to Control Center), media/notification/volume/network/power cluster.
- [x] **SwayNC notification integration** (`components/Notification.qml`): minimal unread bell; 380px vertical frosted-glass SwayNC monolith.
- [x] **Power Grid Dip wallpaper tracking** (`services/Theme.qml`): cache-bypass reload signal and synchronized dip/restore animation.
- [x] **Fullscreen PowerMenu** (`layers/PowerMenu.qml`): lock/suspend/logout/reboot/shutdown/hibernate/cancel, `execDetached`, Hyprland blur layer rule.
- [x] **Calendar & Weather board** (`layers/CalendarPopup.qml`): high-precision clock, JMA Open-Meteo backend, 47-prefecture/city selector, paired calendar cards, `exclusiveZone: -1`.
- [x] **Audio panel** (`layers/AudioPanel.qml`): PipeWire output/input selection, per-app stream volume, overdrive safety lock, effects page.
- [x] **Network & Bluetooth terminal** (`layers/NetworkPanel.qml`): uplink/recon/peripherals/mesh rails, `iwd`/`bluetoothctl` integration, live RTT/throughput.
- [x] **Smart Island media player** (`components/MediaPill.qml`): 520px expansion, vinyl disk, seamless marquee, dead-reckoning seek bar.
- [x] **eww retirement**: removed calls from wallpaper scripts, Hyprland layer rules, and autostart; `set_hyprlock.sh` relocated to `~/.config/hypr/scripts/`.

### Design & panel series
- [x] **PR #22 — ControlCenter 4-tab rebuild**: `MAIN`/`CAPTURE`/`LOOK`/`TOOLS` plus `EditView`, fixed `1000x560` deck, IPC Night Light toggle, `cpupower` auto-detect, OCR/QR via `execDetached`, atomic config writes.
- [x] **PR #23 — Matte graphite palette unification**: `#161616`/`#1d1d1d` with `+7` tonal steps across `Theme.qml`, `ControlCenterPanel`, `SystemTelemetryPanel`, `CalendarPopup`, `Network/MasterView`, `docs/design-axis.md`.
- [x] **PR #24 — Audio & Network sub-modal unification**: borderless matte palette, pressed feedback, mute-aware Nerd Font icons for Audio `OUTPUT`/`INPUT` headers (`16px`).

### Current branch (`perf/net-monitor-event-driven`)
- [x] **Event-driven network monitor**: `scripts/net_monitor.py` uses Linux `AF_NETLINK`/`NETLINK_ROUTE` with `selectors`, `0.2s` debounce, zero idle subprocess spawns, `time.monotonic()` timing, clean `SIGTERM`/`SIGINT` shutdown.
- [x] **Option C explicit multi-monitor bindings**: `primaryScreen` pinned to `DP-1` (fallback first screen) for TopBar, Calendar, Telemetry, Audio, Network, and ControlCenter; `focusedScreen` (Hyprland focused monitor, fallback `primaryScreen`) for PowerMenu.

---

## 3. Open Backlog

### 🔲 Hyprland keybindings integration
- Expose `IpcHandler` toggles and bind shortcuts in Hyprland config for PowerMenu, Calendar, Control Center, Audio, Network, and Telemetry panels.

### 🔲 Optional hardening / cleanup
- **cpupower sudoers setup**: optional passwordless permission for frequency/governor controls.
- **monitors.conf cleanup**: `.config/hypr/monitors.conf` is untracked by yadm and still has `2559x0` vs `2560x0` in `conf.d/monitors.conf`; align or retire if desired.
- **Future dual-QHD TopBar**: add per-monitor `Variants` only if hardware changes to two QHD displays.
