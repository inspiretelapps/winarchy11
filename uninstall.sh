#!/bin/bash
# Remove Winarchy 11: back to Omarchy mode first, then everything setup added,
# then the plugin. Your Winarchy settings (~/.config/winarchy) stay unless
# --purge. The extras (OpenXplorer, OmaTask, icons, font) stay installed.
#
#   winarchy uninstall [--dry-run] [--purge]

set -euo pipefail

CONFIG=${XDG_CONFIG_HOME:-$HOME/.config}
STATE=${XDG_STATE_HOME:-$HOME/.local/state}
DATA=${XDG_DATA_HOME:-$HOME/.local/share}/winarchy
BIN=$HOME/.local/bin
HYPRLAND=$CONFIG/hypr/hyprland.lua
PLUGIN_ID=io.github.inspiretelapps.winarchy
PLUGIN=$CONFIG/omarchy/plugins/$PLUGIN_ID
DRY=0; PURGE=0
for arg in "$@"; do
  case $arg in
    --dry-run|-n) DRY=1 ;;
    --purge) PURGE=1 ;;
    *) echo "usage: winarchy uninstall [--dry-run] [--purge]" >&2; exit 2 ;;
  esac
done
say() { printf '%s\n' "$*"; }
run() { if (( DRY )); then say "  would: $*"; else "$@"; fi; }

# One function, read whole before it starts: it deletes the file it is in.
main() {
  if [[ $(cat "$STATE/winarchy/mode" 2>/dev/null) == windows ]]; then
    say "Switching back to Omarchy mode"
    if (( DRY )); then
      WINARCHY_DRY_RUN=1 "$BIN/winarchy" mode omarchy
    else
      "$BIN/winarchy" mode omarchy
      [[ $(cat "$STATE/winarchy/mode" 2>/dev/null) != windows ]] || { echo "could not switch back; nothing was removed" >&2; exit 1; }
    fi
  fi

  local current; current=$(cat "$STATE/omarchy/current/theme.name" 2>/dev/null || true)
  if [[ $current == winarchy-11-* ]]; then
    say "The Winarchy theme is still applied: switching to Omarchy's default theme"
    run omarchy-theme-set tokyo-night
  fi

  if [[ -f $HYPRLAND ]] && grep -q -- '-- winarchy$' "$HYPRLAND"; then
    say "Taking the Winarchy hook out of hyprland.lua"
    local backup tmp; backup=$STATE/winarchy/install-backups/uninstall-$(date +%Y%m%d-%H%M%S)
    run mkdir -p "$backup"
    run cp -a "$HYPRLAND" "$backup/hyprland.lua"
    if (( ! DRY )); then
      tmp=$(mktemp)
      grep -v -- '-- winarchy$' "$HYPRLAND" >"$tmp" && cat "$tmp" >"$HYPRLAND"
      rm -f "$tmp"
    fi
  fi

  if systemctl --user is-enabled winarchy-appearance.timer >/dev/null 2>&1; then
    run systemctl --user disable --now winarchy-appearance.timer
  fi

  # Winarchy off the bar and out of the shell's lists, wherever it stands.
  if [[ -f $CONFIG/omarchy/shell.json ]]; then
    say "Taking Winarchy off the bar"
    if (( ! DRY )); then
      local json; json=$(mktemp)
      jq --arg id "$PLUGIN_ID" '
        def ours: ((if type == "object" then .id else . end) // "") as $i | $i == $id or ($i | test("^winarchy\\."));
        def without: if type == "array" then map(select(ours | not)) else . end;
        if .bar.layout then .bar.layout |= map_values(without) else . end
        | if .plugins then .plugins |= without else . end
        | if .disabledPlugins then .disabledPlugins |= without else . end
      ' "$CONFIG/omarchy/shell.json" >"$json" && cat "$json" >"$CONFIG/omarchy/shell.json"
      rm -f "$json"
    fi
  fi

  say "Removing files"
  local path
  for path in "$CONFIG"/omarchy/plugins/winarchy-common "$CONFIG"/omarchy/plugins/winarchy.* "$CONFIG"/omarchy/themes/winarchy-11-* \
              "$CONFIG/hypr/winarchy.lua" "$BIN/winarchy" "$BIN/winarchy-update" "$DATA/uninstall.sh" \
              "$CONFIG/omarchy/hooks/theme-set.d/winarchy" "$CONFIG/omarchy/lock-designs/Windows-11.qml" \
              "$CONFIG/systemd/user/winarchy-appearance.service" "$CONFIG/systemd/user/winarchy-appearance.timer"; do
    if [[ -e $path || -L $path ]]; then run rm -rf "$path"; say "  $path"; fi
  done
  (( DRY )) || systemctl --user daemon-reload 2>/dev/null || true

  if (( PURGE )); then run rm -rf "$CONFIG/winarchy" "$STATE/winarchy"; fi

  if [[ -e $PLUGIN || -L $PLUGIN ]]; then
    say "Removing the plugin"
    run omarchy-plugin-remove "$PLUGIN_ID" --yes
  fi

  (( DRY )) || hyprctl reload >/dev/null 2>&1 || true
  say "Winarchy 11 is removed."
  exit 0
}

main
