# yosana-dotfiles

> **Personal configuration files for Arch Linux (Hyprland + Quickshell).**

---

## Environment

| Component | Name |
| --------- | ---- |
| **OS** | Arch Linux |
| **WM / Compositor** | Hyprland (`hyprlua` Lua backend) |
| **Shell / Bar** | Quickshell (legacy EWW retained) |
| **Launcher** | Rofi |
| **Notifications** | SwayNC |
| **Theming** | Pywal (`wal`) |
| **Screenshot** | Grim + Slurp + Satty |
| **Terminal** | Kitty |
| **Shell** | Zsh |
| **Editor** | Neovim |
| **Dotfiles** | yadm |

## Structure

- `.config/hypr/` — Modular Hyprland configuration via Lua ([ARCHITECTURE.md](.config/hypr/ARCHITECTURE.md))
- `.config/quickshell/` — Custom desktop shell, telemetry, and panel modules ([PHILOSOPHY.md](.config/quickshell/PHILOSOPHY.md))
- `.config/rofi/`, `.config/swaync/`, `.config/kitty/`, `.config/nvim/`, `.config/satty/` — Application & visual configs
- `.config/eww/` — Retained legacy widget configurations

## Notes

- **Backup first:** Please back up your existing settings before applying.
- **As-is:** Some settings are excluded for privacy or hardware-specific reasons.
- **DIY:** You may need to adjust configs (monitor layout, GPU/sensor paths, drivers) to fit your environment.
- **No maintenance guarantee:** Updates are irregular.

Free to use and customize.
