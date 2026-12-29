# shellcheck shell=bash
# Which files are Winarchy's: sourced by install.sh, uninstall.sh and winarchy.
#
# Every file Winarchy puts on the machine is listed with its checksum in
# ~/.local/state/winarchy/installed ("sha256  /path", as sha256sum writes it).
# Nothing that is not on the list is replaced or removed, and a listed file
# that was changed since is moved to a backup instead of being lost.

OWNED_LIST=${XDG_STATE_HOME:-$HOME/.local/state}/winarchy/installed
declare -gA OWNED=() WANTED=() WANTED_MODE=()
OWNED_BACKUP=""   # the folder changed files go to; made when first needed

owned_sum() { local sum; sum=$(sha256sum <"$1") && printf '%s' "${sum%% *}"; }

owned_load() {
  local sum path
  OWNED=()
  [[ -f $OWNED_LIST ]] || return 0
  while read -r sum path; do
    [[ $sum =~ ^[0-9a-f]{64}$ && $path == /* && $path != */../* ]] && OWNED[$path]=$sum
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
# checkout's path in .repo. Their files are the exact names given here; they are
# copied to a backup first, then taken as Winarchy's.
owned_adopt() {
  local root file backup config=${XDG_CONFIG_HOME:-$HOME/.config}
  [[ ! -f $OWNED_LIST && -f ${XDG_CONFIG_HOME:-$HOME/.config}/winarchy/.repo ]] || return 0
  backup=$(dirname "$OWNED_LIST")/install-backups/before-list-$(date +%Y%m%d-%H%M%S)
  # Made later by winarchy itself, so only when they say so.
  for file in "$config"/systemd/user/winarchy-appearance.{service,timer}; do
    grep -qs '^Description=Winarchy 11: ' "$file" && set -- "$@" "$file"
  done
  file=$config/omarchy/lock-designs/Windows-11.qml
  cmp -s "$config/omarchy/plugins/winarchy-common/lock/Windows-11.qml" "$file" && set -- "$@" "$file"
  for root in "$@"; do
    [[ -e $root && ! -L $root ]] || continue
    if [[ ${OWNED_DRY:-0} != 1 ]]; then
      mkdir -p "$backup$(dirname "$root")"
      cp -a "$root" "$backup$root"
    fi
    while IFS= read -r -d '' file; do OWNED[$file]=$(owned_sum "$file"); done < <(find "$root" -type f -print0)
  done
  printf 'An earlier Winarchy install without a file list: taking over its files (copy in %s)\n' "$backup"
}
