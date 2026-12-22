#!/bin/bash
# Set Winarchy 11 up in this user's Omarchy, without turning it on.
#
#   winarchy setup, or ./install.sh in a checkout:
#     (nothing)   say what will change, ask, then set up (or update)
#     --yes       do not ask
#     --dry-run   show every step and change nothing
#     --extras    also install what makes it look like Windows: the Inter font,
#                 the Win11 icon theme, OpenXplorer (File Explorer, built from
#                 source with Winarchy's patch), OmaTask (Task Manager,
#                 likewise) and Window Zones (drag snapping). Each step asks
#                 for your password where it needs it.
#
# Afterwards `winarchy mode windows` switches to the Windows desktop and
# `winarchy mode omarchy` back. `winarchy uninstall` removes everything again.
#
# What it touches, all inside your home folder:
#   ~/.config/omarchy/plugins/io.github.inspiretelapps.winarchy
#                                            the plugin (copied, when this is
#                                            run from a checkout elsewhere)
#   ~/.config/omarchy/themes/winarchy-11-*   the two themes (copied)
#   ~/.config/omarchy/hooks/theme-set.d/winarchy  icons after a theme switch
#   ~/.config/hypr/winarchy.lua              loads the plugin's Hyprland module
#   ~/.config/hypr/hyprland.lua              three lines, each ending "-- winarchy"
#   ~/.local/bin/winarchy, winarchy-update   the command
#   ~/.local/share/winarchy/uninstall.sh     to remove it all, even without the plugin
#   ~/.config/winarchy/                      Winarchy's own settings
# Without --extras nothing under /usr is changed and no packages are installed.

set -euo pipefail

REPO=$(cd "$(dirname "$0")" && pwd)
CONFIG=${XDG_CONFIG_HOME:-$HOME/.config}
STATE=${XDG_STATE_HOME:-$HOME/.local/state}
BIN=$HOME/.local/bin
PLUGINS=$CONFIG/omarchy/plugins
PLUGIN_ID=io.github.inspiretelapps.winarchy
PLUGIN=$PLUGINS/$PLUGIN_ID
DATA=${XDG_DATA_HOME:-$HOME/.local/share}/winarchy
# Winarchy up to 0.1 was these ten folders.
OLD_PLUGINS=(winarchy-common winarchy.taskbar winarchy.overflow winarchy.tray winarchy.start winarchy.quicksettings
             winarchy.notifcenter winarchy.taskview winarchy.settings winarchy.desktop)
THEMES=$CONFIG/omarchy/themes
HYPR=$CONFIG/hypr
HYPRLAND=$HYPR/hyprland.lua
say() { printf '%s\n' "$*"; }
warn() { printf 'warning: %s\n' "$*" >&2; }
die() { printf 'install.sh: %s\n' "$*" >&2; exit 1; }
DRY=0
EXTRAS=0
YES=0
for arg in "$@"; do
  case $arg in
    --dry-run|-n) DRY=1 ;;
    --extras) EXTRAS=1 ;;
    --yes|-y) YES=1 ;;
    -h|--help) sed -n '2,33p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) die "unknown option $arg (--yes, --dry-run, --extras)" ;;
  esac
done


run() { if (( DRY )); then say "  would: $*"; else "$@"; fi; }
# A fresh copy of a folder, without what only a checkout needs.
copy_folder() {
  rm -rf "$2"
  mkdir -p "$2"
  tar -C "$1" --exclude=./.git --exclude=./docs/screenshots -cf - . | tar -C "$2" -xf -
}

# ------------------------------------------------------------- checks
say "Checking this system"
command -v omarchy-version >/dev/null || die "Omarchy was not found. Winarchy 11 is an Omarchy extension."
version=$(omarchy-version | sed 's/^v//') || true
[[ -n $version ]] || die "could not read the Omarchy version (omarchy-version printed nothing)"
major=${version%%.*}; rest=${version#*.}; minor=${rest%%.*}
if [[ ! $major$minor =~ ^[0-9]+$ ]]; then
  warn "Omarchy reports version '$version' (a development checkout?): Winarchy 11 is made for 4.6 or later"
elif (( major < 4 || (major == 4 && minor < 6) )); then
  die "Omarchy $version is too old: Winarchy 11 needs 4.6 or later (omarchy update)"
fi
say "  Omarchy $version"
[[ -f $HYPRLAND ]] || die "no $HYPRLAND: Omarchy 4.6 configures Hyprland in Lua"
grep -q 'default.hypr.omarchy' "$HYPRLAND" || die "$HYPRLAND does not load Omarchy's defaults; not touching it"
for tool in jq hyprctl omarchy-shell; do
  command -v "$tool" >/dev/null || die "$tool is needed"
done
command -v fd >/dev/null || warn "fd is missing: Start's file search needs it (omarchy pkg add fd)"
[[ -f /usr/lib/omarchy-hyprland-titlebars/titlebars.so ]] || warn "Omarchy's titlebars are not installed: windows will have no Windows-style title bar"
if (( ! EXTRAS )); then
  command -v openxplorer >/dev/null || say "  optional: OpenXplorer, the Windows 11 File Explorer (winarchy setup --extras)"
  command -v omatask >/dev/null || say "  optional: OmaTask, the Task Manager (winarchy setup --extras)"
  [[ -d /usr/share/icons/Win11 ]] || say "  optional: Win11 icon theme (winarchy setup --extras)"
fi
if ! fc-list : family 2>/dev/null | grep -iE 'Segoe UI Variable|Inter' >/dev/null; then
  (( EXTRAS )) || warn "neither Segoe UI Variable nor Inter is installed; Winarchy falls back to Noto Sans (winarchy setup --extras adds Inter)"
fi

[[ $REPO -ef $PLUGIN || ! -d $PLUGIN/.git ]] ||
  die "Winarchy came from 'omarchy plugin add'. Update it with 'omarchy plugin update $PLUGIN_ID', or remove it first to install from this checkout"

# ------------------------------------------------------------ consent
if (( ! DRY && ! YES )); then
  cat <<EOF

Winarchy 11 will now
  - add two themes, Winarchy 11 Light and Dark
  - add three marked lines to $HYPRLAND, after backing it up
  - put the 'winarchy' command in $BIN

Nothing is switched on by that alone. Turning the Windows desktop on then saves
your bar, theme and workspace layouts first, and 'winarchy mode omarchy' puts
them back. 'winarchy uninstall' removes all of it.

EOF
  [[ -t 0 ]] || die "this needs a yes: run it in a terminal, or pass --yes"
  if command -v gum >/dev/null; then
    gum confirm "Set Winarchy 11 up?" || exit 130
  else
    read -r -p "Set Winarchy 11 up? [y/N] " answer
    [[ $answer == [yY]* ]] || exit 130
  fi
fi

# ------------------------------------------------------------- backup
stamp=$(date +%Y%m%d-%H%M%S)
backup=$STATE/winarchy/install-backups/$stamp
say "Backing up hyprland.lua to $backup"
run mkdir -p "$backup"
run cp -a "$HYPRLAND" "$backup/hyprland.lua"

# ------------------------------------------------------------- files
if [[ ! $REPO -ef $PLUGIN ]]; then
  say "Installing the plugin"
  run mkdir -p "$PLUGINS"
  # A symlink from a development setup is replaced by a copy: the shell only
  # notices edits to plugin files that live under ~/.config.
  if [[ -L $PLUGIN ]]; then run rm -f "$PLUGIN"; fi
  run copy_folder "$REPO" "$PLUGIN"
  run omarchy-shell -q shell rescanPlugins
fi

say "Installing the themes"
run mkdir -p "$THEMES"
for dir in "$REPO"/themes/*; do
  run copy_folder "$dir" "$THEMES/$(basename "$dir")"
  say "  $(basename "$dir")"
done

say "Installing the Hyprland module and the winarchy command"
# Only a pointer, so that updating the plugin updates the module. With the
# plugin gone it fails inside hyprland.lua's pcall, and Hyprland starts as usual.
if (( ! DRY )); then
  cat >"$HYPR/winarchy.lua" <<'EOF'
-- Winarchy 11: loads the Windows mode module from the plugin.
return dofile((os.getenv("XDG_CONFIG_HOME") or (os.getenv("HOME") .. "/.config"))
  .. "/omarchy/plugins/io.github.inspiretelapps.winarchy/hypr/winarchy.lua")
EOF
else
  say "  would write $HYPR/winarchy.lua"
fi
run mkdir -p "$BIN" "$DATA" "$CONFIG/winarchy" "$STATE/winarchy"
run install -m 0755 "$REPO/bin/winarchy" "$BIN/winarchy"
run install -m 0755 "$REPO/bin/winarchy-update" "$BIN/winarchy-update"
run install -m 0755 "$REPO/uninstall.sh" "$DATA/uninstall.sh"
if (( ! DRY )) && [[ ! -e $STATE/winarchy/mode ]]; then echo omarchy >"$STATE/winarchy/mode"; fi

# ------------------------------------------------- from nine plugins to one
old=()
for id in "${OLD_PLUGINS[@]}"; do
  if [[ -e $PLUGINS/$id || -L $PLUGINS/$id ]]; then old+=("$id"); fi
done
if (( ${#old[@]} )); then
  say "Moving the taskbar over from the old separate plugins (kept in $backup/plugins)"
  if (( DRY )); then
    WINARCHY_DRY_RUN=1 bash "$REPO/bin/winarchy" migrate
  else
    for file in "$CONFIG/omarchy/shell.json" "$STATE/winarchy/taskbar.json"; do
      if [[ -f $file ]]; then cp -a "$file" "$backup/"; fi
    done
    bash "$PLUGIN/bin/winarchy" migrate
  fi
  run mkdir -p "$backup/plugins"
  for id in "${old[@]}"; do run mv "$PLUGINS/$id" "$backup/plugins/$id"; done
  # The lock screen design names the plugin's folder.
  design=$CONFIG/omarchy/lock-designs/Windows-11.qml
  if [[ -f $design ]]; then run cp "$REPO/plugins/winarchy-common/lock/Windows-11.qml" "$design"; fi
fi

# Omarchy resets the icon theme on every theme switch; this puts the Win11
# icons back afterwards while Windows mode is on (and does nothing otherwise).
say "Installing the theme-set hook"
run mkdir -p "$CONFIG/omarchy/hooks/theme-set.d"
if (( ! DRY )); then
  printf '#!/bin/bash\n# Winarchy 11: Win11 icons after a theme switch, in Windows mode only.\nexec "$HOME/.local/bin/winarchy" theme-hook "$@"\n' >"$CONFIG/omarchy/hooks/theme-set.d/winarchy"
  chmod +x "$CONFIG/omarchy/hooks/theme-set.d/winarchy"
fi
# Where winarchy-update pulls from, for an install from a checkout.
if (( ! DRY )) && [[ ! $REPO -ef $PLUGIN ]]; then printf '%s\n' "$REPO" >"$CONFIG/winarchy/.repo"; fi

# ------------------------------------------------------------- hook
# Three lines, each marked, so uninstall.sh can take exactly them out again.
# install() has to run before anything else wraps the titlebar buttons, so
# it goes right after Omarchy's bootstrap; apply() goes last.
if grep -q -- '-- winarchy$' "$HYPRLAND"; then
  say "hyprland.lua already loads Winarchy"
else
  say "Adding the Winarchy hook to hyprland.lua"
  if (( DRY )); then
    say "  would add after the bootstrap line:"
    say '    local winarchy_ok, winarchy = pcall(require, "hypr.winarchy") -- winarchy'
    say '    if winarchy_ok then winarchy.install() end -- winarchy'
    say "  would append: if winarchy_ok then winarchy.apply() end -- winarchy"
  else
    tmp=$(mktemp)
    awk '
      { print }
      !done && /bootstrap\.lua/ {
        print "local winarchy_ok, winarchy = pcall(require, \"hypr.winarchy\") -- winarchy"
        print "if winarchy_ok then winarchy.install() end -- winarchy"
        done = 1
      }
      END {
        if (!done) exit 3
        print ""
        print "if winarchy_ok then winarchy.apply() end -- winarchy"
      }
    ' "$HYPRLAND" >"$tmp" || { rm -f "$tmp"; die "could not find Omarchy's bootstrap line in $HYPRLAND; add the hook by hand (the three lines are in install.sh, marked -- winarchy)"; }
    cat "$tmp" >"$HYPRLAND"
    rm -f "$tmp"
  fi
fi

if (( ! DRY )); then
  hyprctl reload >/dev/null 2>&1 || true
  sleep 1
  errors=$(hyprctl configerrors 2>/dev/null | sed '/^$/d')
  if [[ -n $errors ]]; then
    warn "Hyprland reports config errors:"
    printf '%s\n' "$errors" >&2
    warn "restoring hyprland.lua from $backup"
    cp -a "$backup/hyprland.lua" "$HYPRLAND"
    hyprctl reload >/dev/null 2>&1 || true
    exit 1
  fi
fi


# ------------------------------------------------------------- extras
# Everything here is optional: Winarchy works without it, but looks less
# like Windows. Each step is skipped when it is already in place.
install_extras() {
  say ""
  say "Installing the extras"

  if fc-list : family 2>/dev/null | grep -iE 'Segoe UI Variable|Inter' >/dev/null; then
    say "  Inter font: already installed"
  else
    say "  Inter font"
    run omarchy pkg add inter-font
  fi

  if command -v fd >/dev/null; then
    say "  fd (Start's file search): already installed"
  else
    say "  fd (Start's file search)"
    run omarchy pkg add fd
  fi

  if [[ -d /usr/share/icons/Win11 ]]; then
    say "  Win11 icon theme: already installed"
  else
    say "  Win11 icon theme (AUR: win11-icon-theme-git)"
    run omarchy-pkg-aur-add win11-icon-theme-git || warn "the icon theme did not install; Winarchy works without it"
  fi

  # OpenXplorer with Winarchy's patch: the binary holds the name of the
  # command the patch's newest part runs.
  if command -v openxplorer >/dev/null && grep -q omarchy-theme-bg-set "$(command -v openxplorer)" 2>/dev/null; then
    say "  OpenXplorer (File Explorer): already installed with Winarchy's patch"
  else
    say "  OpenXplorer (File Explorer): building from source, a few minutes"
    if ! command -v cargo >/dev/null; then
      run omarchy pkg add rustup
      run rustup default stable
    fi
    pacman -Q base-devel >/dev/null 2>&1 || run omarchy pkg add base-devel
    run "$REPO/tools/build-openxplorer.sh"
  fi
  # Windows 11's navigation pane icons are a size up from OpenXplorer's own
  # default; set it only where nobody has chosen one yet.
  local ox=$CONFIG/winspace/settings.json
  if (( ! DRY )) && ! pgrep -x openxplorer >/dev/null; then
    if [[ ! -f $ox ]]; then
      mkdir -p "$(dirname "$ox")"
      printf '{"version": 2, "preferences": {"sidebarIconSize": 22}}\n' >"$ox"
      chmod 600 "$ox"
    elif [[ $(jq '.preferences.sidebarIconSize // empty' "$ox" 2>/dev/null) == "" ]]; then
      local tmp; tmp=$(mktemp)
      jq '.preferences.sidebarIconSize = 22' "$ox" >"$tmp" && cat "$tmp" >"$ox"
      rm -f "$tmp"
    fi
  fi

  # OmaTask with Winarchy's patch: it reads the variable the patch adds.
  if command -v omatask >/dev/null && grep -q OMATASK_STYLE "$(command -v omatask)" 2>/dev/null; then
    say "  OmaTask (Task Manager): already installed with Winarchy's patch"
  else
    say "  OmaTask (Task Manager): building from source, about a minute"
    pacman -Q qt6-base qt6-declarative >/dev/null 2>&1 || run omarchy pkg add qt6-base qt6-declarative
    pacman -Q base-devel >/dev/null 2>&1 || run omarchy pkg add base-devel
    run "$REPO/tools/build-omatask.sh"
  fi

  if [[ -d $PLUGINS/io.github.derjungeherr.window-zones ]]; then
    say "  Window Zones (drag snapping): already installed"
  else
    say "  Window Zones (drag snapping and the snap layout panel)"
    run omarchy plugin add https://github.com/DerJungeHerr/omarchy-window-zones --enable --yes
  fi
}
(( EXTRAS )) && install_extras

case ":$PATH:" in *":$BIN:"*) ;; *) warn "$BIN is not on PATH; the titlebar's minimize button and Win + D need it" ;; esac

say ""
if [[ $(cat "$STATE/winarchy/mode" 2>/dev/null) == windows ]]; then
  say "Winarchy 11 is updated. Windows mode is on: 'winarchy mode windows' re-applies it, and the shell picks up new plugin code after 'omarchy restart shell'."
else
  say "Winarchy 11 is installed (still in Omarchy mode)."
fi
say "  winarchy mode windows    switch to the Windows 11 desktop"
say "  winarchy mode omarchy    switch back"
say "  winarchy doctor          check the installation"
