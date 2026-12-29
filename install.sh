#!/bin/bash
# Install Winarchy 11 into this user's Omarchy, without turning it on.
#
#   ./install.sh            install (or update) the themes, shell plugins,
#                           Hyprland module and the `winarchy` command
#   ./install.sh --dry-run  show what would change and change nothing
#   ./install.sh --extras   also install what makes it look like Windows:
#                           the Inter font, the Win11 icon theme, OpenXplorer
#                           (File Explorer, built from source with Winarchy's
#                           patch), OmaTask (Task Manager, likewise) and, if you
#                           say yes to it, Window Zones (drag snapping). Asks
#                           for your password where it needs it.
#
# Afterwards `winarchy mode windows` switches to the Windows desktop and
# `winarchy mode omarchy` back. ./uninstall.sh removes everything again.
#
# What it touches, all inside your home folder:
#   ~/.config/omarchy/plugins/winarchy*      shell plugins (copied)
#   ~/.config/omarchy/themes/winarchy-11-*   the two themes (copied)
#   ~/.config/hypr/winarchy.lua              Windows-mode Hyprland module
#   ~/.config/hypr/hyprland.lua              three lines, each ending "-- winarchy"
#   ~/.local/bin/winarchy, winarchy-update   the command
#   ~/.config/winarchy/                      Winarchy's own settings
#   ~/.local/state/winarchy/                 backups, and the list of installed files
# A file or folder with one of these names that Winarchy did not install is
# never replaced: the install stops and names it.
# Without --extras nothing under /usr is changed and no packages are installed.

set -euo pipefail

REPO=$(cd "$(dirname "$0")" && pwd)
CONFIG=${XDG_CONFIG_HOME:-$HOME/.config}
STATE=${XDG_STATE_HOME:-$HOME/.local/state}
BIN=$HOME/.local/bin
PLUGINS=$CONFIG/omarchy/plugins
THEMES=$CONFIG/omarchy/themes
HYPR=$CONFIG/hypr
HYPRLAND=$HYPR/hyprland.lua
say() { printf '%s\n' "$*"; }
warn() { printf 'warning: %s\n' "$*" >&2; }
die() { printf 'install.sh: %s\n' "$*" >&2; exit 1; }
DRY=0
EXTRAS=0
for arg in "$@"; do
  case $arg in
    --dry-run|-n) DRY=1 ;;
    --extras) EXTRAS=1 ;;
    -h|--help) sed -n '2,27p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) die "unknown option $arg (--dry-run, --extras)" ;;
  esac
done


run() { if (( DRY )); then say "  would: $*"; else "$@"; fi; }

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
  command -v openxplorer >/dev/null || say "  optional: OpenXplorer, the Windows 11 File Explorer (./install.sh --extras)"
  command -v omatask >/dev/null || say "  optional: OmaTask, the Task Manager (./install.sh --extras)"
  [[ -d /usr/share/icons/Win11 ]] || say "  optional: Win11 icon theme (./install.sh --extras)"
fi
if ! fc-list : family 2>/dev/null | grep -iE 'Segoe UI Variable|Inter' >/dev/null; then
  (( EXTRAS )) || warn "neither Segoe UI Variable nor Inter is installed; Winarchy falls back to Noto Sans (./install.sh --extras adds Inter)"
fi

# ------------------------------------------------------------- whose files
# Only what an earlier install listed as its own is replaced; anything else
# with one of these names stops the install before it changes a thing.
source "$REPO/plugins/winarchy-common/owned.sh"
OWNED_DRY=$DRY
hook=$(mktemp)
trap 'rm -f "$hook"' EXIT
# Omarchy resets the icon theme on every theme switch; this puts the Win11
# icons back afterwards while Windows mode is on (and does nothing otherwise).
printf '#!/bin/bash\n# Winarchy 11: Win11 icons after a theme switch, in Windows mode only.\nexec "$HOME/.local/bin/winarchy" theme-hook "$@"\n' >"$hook"

roots=()
for dir in "$REPO"/plugins/winarchy*; do
  roots+=("$PLUGINS/$(basename "$dir")"); owned_want_tree "$dir" "$PLUGINS/$(basename "$dir")"
done
for dir in "$REPO"/themes/winarchy-11-*; do
  roots+=("$THEMES/$(basename "$dir")"); owned_want_tree "$dir" "$THEMES/$(basename "$dir")"
done
roots+=("$HYPR/winarchy.lua" "$BIN/winarchy" "$BIN/winarchy-update" "$CONFIG/omarchy/hooks/theme-set.d/winarchy")
owned_want "$REPO/hypr/winarchy.lua" "$HYPR/winarchy.lua"
owned_want "$REPO/bin/winarchy" "$BIN/winarchy" 755
owned_want "$REPO/bin/winarchy-update" "$BIN/winarchy-update" 755
owned_want "$hook" "$CONFIG/omarchy/hooks/theme-set.d/winarchy" 755

owned_load
owned_adopt "${roots[@]}"
conflicts=$(owned_conflicts "${roots[@]}" | sort -u)
if [[ -n $conflicts ]]; then
  printf '%s\n' "$conflicts" | sed 's/^/  /' >&2
  die "the above was not put there by Winarchy, so it is left alone. Move or rename it and run this again. Nothing was changed."
fi

# ------------------------------------------------------------- backup
stamp=$(date +%Y%m%d-%H%M%S)
backup=$STATE/winarchy/install-backups/$stamp
say "Backing up hyprland.lua to $backup"
run mkdir -p "$backup"
run cp -a "$HYPRLAND" "$backup/hyprland.lua"

# ------------------------------------------------------------- files
say "Installing ${#WANTED[@]} files, listed in $OWNED_LIST"
for root in "${roots[@]}"; do say "  $root"; done
if (( ! DRY )); then
  mkdir -p "$CONFIG/winarchy" "$STATE/winarchy"
  owned_apply
  # Files of an earlier version that this one no longer has.
  for path in "${!OWNED[@]}"; do
    [[ -z ${WANTED[$path]:-} ]] || continue
    case $path in
      "$PLUGINS"/*) owned_drop "$path" "$PLUGINS" ;;
      "$THEMES"/*) owned_drop "$path" "$THEMES" ;;
    esac
  done
  owned_save
  printf '%s\n' "$REPO" >"$CONFIG/winarchy/.repo"
fi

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
# Window Zones is someone else's plugin and runs inside the Omarchy shell, so it
# has a question of its own, and comes at the version Winarchy was tested with.
install_window_zones() {
  local url=https://github.com/DerJungeHerr/omarchy-window-zones
  local rev=de4f96a6c0751657a7d076d8e62a64634d07fe87 answer="" src
  say ""
  say "  Window Zones: snapping by dragging a window to an edge, and the snap layout"
  say "  panel. It is a separate plugin by DerJungeHerr that runs inside the Omarchy"
  say "  shell: $url at ${rev:0:7}"
  if [[ -t 0 ]]; then read -rp "  Add it and turn it on? [y/N] " answer || true; fi
  if [[ ! $answer =~ ^[Yy] ]]; then
    say "  Window Zones: not added (run ./install.sh --extras again to be asked again)"
    return 0
  fi
  src=$(mktemp -d)
  # One chain, so nothing is added unless exactly that commit is checked out.
  git clone -q "$url" "$src/window-zones" &&
    git -C "$src/window-zones" reset -q --hard "$rev" &&
    [[ $(git -C "$src/window-zones" rev-parse HEAD) == "$rev" ]] &&
    omarchy plugin add "file://$src/window-zones" --enable --yes &&
    git -C "$PLUGINS/io.github.derjungeherr.window-zones" remote set-url origin "$url" ||
    warn "Window Zones could not be added"
  rm -rf "$src"
}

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
    say "  Win11 icon theme (AUR: win11-icon-theme-git, at a fixed version)"
    pacman -Q base-devel >/dev/null 2>&1 || run omarchy pkg add base-devel
    run "$REPO/tools/build-win11-icons.sh"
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
    run "$REPO/tools/build-omatask.sh" || warn "OmaTask was not installed"
  fi

  if [[ -d $PLUGINS/io.github.derjungeherr.window-zones ]]; then
    say "  Window Zones (drag snapping): already installed"
  elif (( DRY )); then
    say "  would ask: add and turn on Window Zones, someone else's shell plugin (drag snapping)"
  else
    install_window_zones
  fi
}
(( EXTRAS )) && install_extras

case ":$PATH:" in *":$BIN:"*) ;; *) warn "$BIN is not on PATH; the titlebar's minimize button and Win + D need it" ;; esac

say ""
if (( DRY )); then
  say "Dry run: nothing was changed."
  exit 0
fi
if [[ $(cat "$STATE/winarchy/mode" 2>/dev/null) == windows ]]; then
  say "Winarchy 11 is updated. Windows mode is on: 'winarchy mode windows' re-applies it, and the shell picks up new plugin code after 'omarchy restart shell'."
else
  say "Winarchy 11 is installed (still in Omarchy mode)."
fi
say "  winarchy mode windows    switch to the Windows 11 desktop"
say "  winarchy mode omarchy    switch back"
say "  winarchy doctor          check the installation"
