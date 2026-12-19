#!/bin/bash
# Remove Winarchy 11: back to Omarchy mode first, then the files install.sh
# added. Your Winarchy settings (~/.config/winarchy) stay unless --purge.
#
#   ./uninstall.sh [--dry-run] [--purge]

set -euo pipefail

CONFIG=${XDG_CONFIG_HOME:-$HOME/.config}
STATE=${XDG_STATE_HOME:-$HOME/.local/state}
BIN=$HOME/.local/bin
HYPRLAND=$CONFIG/hypr/hyprland.lua
DRY=0; PURGE=0
for arg in "$@"; do
  case $arg in
    --dry-run|-n) DRY=1 ;;
    --purge) PURGE=1 ;;
    *) echo "usage: uninstall.sh [--dry-run] [--purge]" >&2; exit 2 ;;
  esac
done
say() { printf '%s\n' "$*"; }
run() { if (( DRY )); then say "  would: $*"; else "$@"; fi; }

if [[ $(cat "$STATE/winarchy/mode" 2>/dev/null) == windows ]]; then
  say "Switching back to Omarchy mode"
  if (( DRY )); then WINARCHY_DRY_RUN=1 "$BIN/winarchy" mode omarchy; else "$BIN/winarchy" mode omarchy; fi
fi

current=$(cat "$STATE/omarchy/current/theme.name" 2>/dev/null || true)
if [[ $current == winarchy-11-* ]]; then
  say "The Winarchy theme is still applied: switching to Omarchy's default theme"
  run omarchy-theme-set tokyo-night
fi

if [[ -f $HYPRLAND ]] && grep -q -- '-- winarchy$' "$HYPRLAND"; then
  say "Taking the Winarchy hook out of hyprland.lua"
  backup=$STATE/winarchy/install-backups/uninstall-$(date +%Y%m%d-%H%M%S)
  run mkdir -p "$backup"
  run cp -a "$HYPRLAND" "$backup/hyprland.lua"
  if (( ! DRY )); then
    tmp=$(mktemp)
    grep -v -- '-- winarchy$' "$HYPRLAND" >"$tmp" && cat "$tmp" >"$HYPRLAND"
    rm -f "$tmp"
  fi
fi

say "Removing files"
for path in "$CONFIG"/omarchy/plugins/winarchy* "$CONFIG"/omarchy/themes/winarchy-11-* \
            "$CONFIG/hypr/winarchy.lua" "$BIN/winarchy" "$BIN/winarchy-update" \
            "$CONFIG/omarchy/hooks/theme-set.d/winarchy" "$CONFIG/omarchy/lock-designs/Windows-11.qml" \
            "$CONFIG/systemd/user/winarchy-appearance.service" "$CONFIG/systemd/user/winarchy-appearance.timer"; do
  [[ -e $path || -L $path ]] && run rm -rf "$path" && say "  $path"
done
if systemctl --user is-enabled winarchy-appearance.timer >/dev/null 2>&1; then
  run systemctl --user disable --now winarchy-appearance.timer
fi
(( DRY )) || systemctl --user daemon-reload 2>/dev/null || true

# Drop Winarchy's plugins from the shell config's enabled list.
if [[ -f $CONFIG/omarchy/shell.json ]] && (( ! DRY )); then
  tmp=$(mktemp)
  jq '.plugins = ((.plugins // []) | map(select(.id | test("^winarchy") | not)))' "$CONFIG/omarchy/shell.json" >"$tmp" && cat "$tmp" >"$CONFIG/omarchy/shell.json"
  rm -f "$tmp"
fi

if (( PURGE )); then
  run rm -rf "$CONFIG/winarchy" "$STATE/winarchy"
fi

(( DRY )) || hyprctl reload >/dev/null 2>&1 || true
say "Winarchy 11 is removed."
