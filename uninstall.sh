#!/bin/bash
# Remove Winarchy 11: back to Omarchy mode first, then exactly the files on
# the list of what was installed (~/.local/state/winarchy/installed). One you
# changed since is moved to a backup, and files of yours beside them stay.
# Your Winarchy settings (~/.config/winarchy) stay unless --purge.
#
#   ./uninstall.sh [--dry-run] [--purge]

set -euo pipefail

CONFIG=${XDG_CONFIG_HOME:-$HOME/.config}
STATE=${XDG_STATE_HOME:-$HOME/.local/state}
BIN=$HOME/.local/bin
REPO=$(cd "$(dirname "$0")" && pwd)
PLUGINS=$CONFIG/omarchy/plugins
THEMES=$CONFIG/omarchy/themes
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

source "$REPO/plugins/winarchy-common/owned.sh"
OWNED_DRY=$DRY
owned_load
if [[ ! -f $OWNED_LIST ]]; then
  # Installed before there was a list: the names this version has, no others.
  roots=("$CONFIG/hypr/winarchy.lua" "$BIN/winarchy" "$BIN/winarchy-update" "$CONFIG/omarchy/hooks/theme-set.d/winarchy")
  for dir in "$REPO"/plugins/winarchy*; do roots+=("$PLUGINS/$(basename "$dir")"); done
  for dir in "$REPO"/themes/winarchy-11-*; do roots+=("$THEMES/$(basename "$dir")"); done
  owned_adopt "${roots[@]}"
  (( DRY || ! ${#OWNED[@]} )) || owned_save
fi
(( ${#OWNED[@]} )) || { say "No list of installed files in $OWNED_LIST: nothing to remove."; exit 0; }

if [[ $(cat "$STATE/winarchy/mode" 2>/dev/null) == windows ]]; then
  say "Switching back to Omarchy mode"
  if (( DRY )); then WINARCHY_DRY_RUN=1 "$BIN/winarchy" mode omarchy; else "$BIN/winarchy" mode omarchy; owned_load; fi
fi

current=$(cat "$STATE/omarchy/current/theme.name" 2>/dev/null || true)
if [[ $current == winarchy-11-* ]]; then
  say "The Winarchy theme is still applied: switching to Omarchy's default theme"
  run omarchy-theme-set tokyo-night
fi

# The three lines install.sh added, word for word.
HOOK=(-e 'local winarchy_ok, winarchy = pcall(require, "hypr.winarchy") -- winarchy'
      -e 'if winarchy_ok then winarchy.install() end -- winarchy'
      -e 'if winarchy_ok then winarchy.apply() end -- winarchy')
if [[ -f $HYPRLAND ]] && grep -qxF "${HOOK[@]}" "$HYPRLAND"; then
  say "Taking the Winarchy hook out of hyprland.lua"
  backup=$STATE/winarchy/install-backups/uninstall-$(date +%Y%m%d-%H%M%S)
  run mkdir -p "$backup"
  run cp -a "$HYPRLAND" "$backup/hyprland.lua"
  if (( ! DRY )); then
    tmp=$(mktemp)
    grep -vxF "${HOOK[@]}" "$HYPRLAND" >"$tmp" && cat "$tmp" >"$HYPRLAND"
    rm -f "$tmp"
  fi
fi

# Turned off through Omarchy while the shell still knows them; Omarchy mode has
# normally taken them out already.
ids=$(omarchy plugin list --json 2>/dev/null | jq -r '.[] | select(.enabled) | .id' 2>/dev/null || true)
for id in $ids; do
  if [[ -n ${OWNED[$PLUGINS/$id/manifest.json]:-} ]]; then
    say "Turning off $id"
    run omarchy plugin disable "$id" || say "  could not turn it off; 'omarchy plugin disable $id' does it by hand"
  fi
done

if systemctl --user is-enabled winarchy-appearance.timer >/dev/null 2>&1; then
  run systemctl --user disable --now winarchy-appearance.timer
fi

say "Removing the ${#OWNED[@]} files on the list"
if (( DRY )); then
  printf '  %s\n' "${!OWNED[@]}" | sort
else
  for path in "${!OWNED[@]}"; do
    case $path in
      "$PLUGINS"/*) owned_drop "$path" "$PLUGINS" ;;
      "$THEMES"/*) owned_drop "$path" "$THEMES" ;;
      *) owned_drop "$path" "$(dirname "$path")" ;;
    esac
  done
  rm -f "$OWNED_LIST"
  for dir in "$PLUGINS"/winarchy* "$THEMES"/winarchy-11-*; do
    [[ -e $dir ]] && say "  $dir stays: it holds files that are not Winarchy's"
  done
  systemctl --user daemon-reload 2>/dev/null || true
  omarchy-shell shell rescanPlugins >/dev/null 2>&1 || true
fi

if (( PURGE )); then
  run rm -rf "$CONFIG/winarchy"
  # The backups stay: they are your files.
  if [[ -d $STATE/winarchy ]]; then
    run find "$STATE/winarchy" -mindepth 1 -maxdepth 1 ! -name install-backups -exec rm -rf {} +
    say "Backups are left in $STATE/winarchy/install-backups"
  fi
else
  run rm -f "$CONFIG/winarchy/.repo"
fi

(( DRY )) || hyprctl reload >/dev/null 2>&1 || true
say "Winarchy 11 is removed."
