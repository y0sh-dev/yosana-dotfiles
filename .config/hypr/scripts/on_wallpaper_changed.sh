#!/usr/bin/env bash
# Sync matugen, hyprlock, and Quickshell when skwd-helm reports a wallpaper change.

WALL="${1:-}"

# Exit silently for missing paths or unsupported media.
[ -n "$WALL" ] || exit 0
[ -f "$WALL" ] || exit 0

# Ignore temporary remote preview thumbnails emitted by skwd-helm watch.
case "$WALL" in
  */skwd-wall-v2/remote-preview/*|"$HOME"/.cache/*) exit 0 ;;
esac

case "${WALL,,}" in
  *.png|*.jpg|*.jpeg|*.webp|*.bmp|*.avif) ;;
  *) exit 0 ;;
esac

# Deduplicate multi-monitor events firing for the same wallpaper within 3 seconds.
CACHE_FILE="$HOME/.cache/skwd_last_hook_wall"
if [ -f "$CACHE_FILE" ] && [ "$(cat "$CACHE_FILE" 2>/dev/null)" = "$WALL" ]; then
  NOW=$(date +%s)
  MTIME=$(stat -c %Y "$CACHE_FILE" 2>/dev/null || echo 0)
  if [ $((NOW - MTIME)) -lt 3 ]; then
    exit 0
  fi
fi

printf '%s\n' "$WALL" > "$CACHE_FILE"

matugen image "$WALL" --mode dark -t scheme-content --source-color-index 0 >/dev/null 2>&1 || true

printf '%s\n' "$WALL" > "$HOME/.config/hypr/current_wallpaper_awww"
bash "$HOME/.config/hypr/scripts/set_hyprlock.sh" >/dev/null 2>&1 || true
printf '%s\n' "$WALL" > "$HOME/.cache/wal_quickshell_reload"
