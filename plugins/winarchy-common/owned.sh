# shellcheck shell=bash
# Which files are Winarchy's: sourced by install.sh, uninstall.sh and winarchy.
#
# Every file Winarchy puts on the machine is listed with its checksum in
# ~/.local/state/winarchy/installed ("sha256  /path", as sha256sum writes it).
# Nothing that is not on the list is replaced or removed, and a listed file
# that was changed since is moved to a backup instead of being lost.

OWNED_CONFIG=${XDG_CONFIG_HOME:-$HOME/.config}
OWNED_LIST=${XDG_STATE_HOME:-$HOME/.local/state}/winarchy/installed
declare -gA OWNED=() WANTED=() WANTED_MODE=()
OWNED_BACKUP=""   # the folder changed files go to; made when first needed

owned_sum() { local sum; sum=$(sha256sum <"$1") && printf '%s' "${sum%% *}"; }

# The only places Winarchy's files can be. A path outside them is never
# installed to, taken over or removed, whatever the list says, and neither is
# one that a linked folder leads out of them.
owned_allowed() {
  local path=$1 dir
  [[ $path == /* && $path != *//* && $path != */./* && $path != */../* && $path != */. && $path != */.. ]] || return 1
  case $path in
    "$OWNED_CONFIG"/omarchy/plugins/*) [[ ${path#"$OWNED_CONFIG"/omarchy/plugins/} =~ ^winarchy(-common|\.(desktop|notifcenter|overflow|quicksettings|settings|start|taskbar|taskview|tray))/. ]] || return 1 ;;
    "$OWNED_CONFIG"/omarchy/themes/*) [[ ${path#"$OWNED_CONFIG"/omarchy/themes/} =~ ^winarchy-11-(dark|light)/. ]] || return 1 ;;
    "$OWNED_CONFIG"/hypr/winarchy.lua | "$OWNED_CONFIG"/omarchy/hooks/theme-set.d/winarchy | \
    "$OWNED_CONFIG"/omarchy/lock-designs/Windows-11.qml | \
    "$OWNED_CONFIG"/systemd/user/winarchy-appearance.service | "$OWNED_CONFIG"/systemd/user/winarchy-appearance.timer | \
    "$HOME"/.local/bin/winarchy | "$HOME"/.local/bin/winarchy-update) return 0 ;;
    *) return 1 ;;
  esac
  # Inside a plugin or theme: no linked folder on the way.
  dir=$(dirname "$path")
  while [[ $dir != "$OWNED_CONFIG"/omarchy/plugins && $dir != "$OWNED_CONFIG"/omarchy/themes ]]; do
    [[ -L $dir ]] && return 1
    dir=$(dirname "$dir")
  done
  return 0
}

owned_load() {
  local sum path
  OWNED=()
  [[ -f $OWNED_LIST ]] || return 0
  while read -r sum path; do
    if [[ $sum =~ ^[0-9a-f]{64}$ ]] && owned_allowed "$path"; then OWNED[$path]=$sum
    else printf 'ignoring a line of %s that is not a Winarchy file: %s\n' "$OWNED_LIST" "$path" >&2; fi
  done <"$OWNED_LIST"
  return 0
}

owned_save() {
  local tmp path
  mkdir -p "$(dirname "$OWNED_LIST")"
  tmp=$(mktemp "$OWNED_LIST.XXXXXX")
  for path in "${!OWNED[@]}"; do printf '%s  %s\n' "${OWNED[$path]}" "$path"; done | sort -k2 >"$tmp"
  mv "$tmp" "$OWNED_LIST"
}

# owned_want source target [mode]: a file to install.
owned_want() { WANTED[$2]=$1; WANTED_MODE[$2]=${3:-644}; }

# owned_want_tree source-folder target-folder: every file in it.
owned_want_tree() {
  local file mode
  while IFS= read -r -d '' file; do
    mode=644; [[ -x $file ]] && mode=755
    owned_want "$file" "$2/${file#"$1"/}" "$mode"
  done < <(find "$1" -type f -print0)
}

# Is anything at or below this path on the list?
owned_under() {
  local path
  [[ -n ${OWNED[$1]:-} ]] && return 0
  for path in "${!OWNED[@]}"; do [[ $path == "$1"/* ]] && return 0; done
  return 1
}

# owned_conflicts root...: print what is in the way and not Winarchy's. A root
# is a folder or file that is to be Winarchy's as a whole.
owned_conflicts() {
  local root path
  for root in "$@"; do
    if [[ -L $root ]] || { [[ -e $root ]] && ! owned_under "$root" && ! owned_same "$root"; }; then
      printf '%s\n' "$root"
    fi
  done
  for path in "${!WANTED[@]}"; do
    owned_allowed "$path" || { printf '%s\n' "$path"; continue; }
    [[ -e $path || -L $path ]] || continue
    [[ -n ${OWNED[$path]:-} && ! -L $path ]] && continue
    owned_same "$path" || printf '%s\n' "$path"
  done
}

# Does this path hold exactly what would be installed there (an install that
# was cut short)?
owned_same() {
  local file
  [[ -L $1 ]] && return 1
  if [[ -d $1 ]]; then
    while IFS= read -r -d '' file; do owned_same "$file" || return 1; done < <(find "$1" ! -type d -print0)
    return 0
  fi
  [[ -f $1 && -n ${WANTED[$1]:-} ]] && cmp -s "${WANTED[$1]}" "$1"
}

owned_keep() {
  [[ -n $OWNED_BACKUP ]] || OWNED_BACKUP=$(dirname "$OWNED_LIST")/install-backups/changed-$(date +%Y%m%d-%H%M%S)
  mkdir -p "$OWNED_BACKUP$(dirname "$1")"
  mv "$1" "$OWNED_BACKUP$1"
  printf '  changed since it was installed, kept as %s\n' "$OWNED_BACKUP$1"
}

# Take one listed file away, and the folders that leaves empty up to $2.
owned_drop() {
  local path=$1 stop=$2 dir
  [[ -n ${OWNED[$path]:-} ]] || return 0
  owned_allowed "$path" || { printf '  not removing %s: it is outside Winarchy'"'"'s folders\n' "$path" >&2; return 0; }
  if [[ -L $path ]] || { [[ -f $path ]] && [[ $(owned_sum "$path") != "${OWNED[$path]}" ]]; }; then owned_keep "$path"
  elif [[ -f $path ]]; then rm -f "$path"; fi
  unset "OWNED[$path]"
  dir=$(dirname "$path")
  while [[ $dir == "$stop"/* ]] && rmdir "$dir" 2>/dev/null; do dir=$(dirname "$dir"); done
  return 0
}

# Install everything wanted. The list is written before the first file, so an
# install that is cut short still knows its files.
owned_apply() {
  local path sum
  for path in "${!WANTED[@]}"; do
    sum=$(owned_sum "${WANTED[$path]}")
    if [[ -f $path && -n ${OWNED[$path]:-} ]]; then
      local now; now=$(owned_sum "$path")
      [[ $now == "$sum" || $now == "${OWNED[$path]}" ]] || owned_keep "$path"
    fi
    OWNED[$path]=$sum
  done
  owned_save
  for path in "${!WANTED[@]}"; do
    if [[ -f $path && ! -L $path ]] && cmp -s "${WANTED[$path]}" "$path"; then continue; fi
    mkdir -p "$(dirname "$path")"
    install -m "${WANTED_MODE[$path]}" "${WANTED[$path]}" "$path"
  done
}

# owned_put source target [mode]: one file, from winarchy itself.
owned_put() {
  local WANTED_ONE
  owned_load
  WANTED=(); WANTED_MODE=()
  owned_want "$1" "$2" "${3:-644}"
  WANTED_ONE=$(owned_conflicts)
  [[ -z $WANTED_ONE ]] || { printf 'not replacing %s: it is not Winarchy'"'"'s\n' "$2" >&2; return 1; }
  owned_apply
}

# Installs from before there was a list (until 29 December 2026) left their
# checkout's path in .repo. legacy-files names every file they can have put
# here, with the checksums it had. Only those are taken over; one that was
# changed since keeps its old checksum, so it goes to the backup rather than
# being lost, and any other file in the same folders is not Winarchy's.
owned_adopt() {
  local list sum name path now
  list=$(dirname "${BASH_SOURCE[0]}")/legacy-files
  [[ ! -f $OWNED_LIST && -f $OWNED_CONFIG/winarchy/.repo && -f $list ]] || return 0
  while read -r sum name; do
    [[ $sum =~ ^[0-9a-f]{64}$ ]] || continue
    case $name in
      plugins/*|themes/*) path=$OWNED_CONFIG/omarchy/$name ;;
      hypr/*) path=$OWNED_CONFIG/$name ;;
      bin/*) path=$HOME/.local/$name ;;
      hook/*) path=$OWNED_CONFIG/omarchy/hooks/theme-set.d/${name#hook/} ;;
      *) continue ;;
    esac
    [[ -f $path && ! -L $path ]] && owned_allowed "$path" || continue
    now=$(owned_sum "$path")
    if [[ $now == "$sum" || -z ${OWNED[$path]:-} ]]; then OWNED[$path]=$sum; fi
    # The lock screen is a copy winarchy itself made of this file.
    path=$OWNED_CONFIG/omarchy/lock-designs/Windows-11.qml
    if [[ $name == */lock/Windows-11.qml && -f $path && ! -L $path && $(owned_sum "$path") == "$sum" ]]; then OWNED[$path]=$sum; fi
  done <"$list"
  # So is the timer, which has the path of the command in it.
  for name in service:ba050a1cb43e66b4c684966dc03071d3eea69af3698fd53d9b6ab3d9d9a49159 timer:a712e26505e1b1fdd7156c5ea53bc88135dc0fb395a673c567fa76b2f5c06c87; do
    path=$OWNED_CONFIG/systemd/user/winarchy-appearance.${name%%:*}
    [[ -f $path && ! -L $path ]] || continue
    now=$(sed 's|^ExecStart=/.*/winarchy theme auto$|ExecStart=winarchy theme auto|' "$path" | sha256sum)
    [[ ${now%% *} == "${name#*:}" ]] && OWNED[$path]=$(owned_sum "$path")
  done
  printf 'An earlier Winarchy install without a file list: %s of its files are taken over\n' "${#OWNED[@]}"
}
