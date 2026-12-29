#!/bin/bash
# Copy the plugins into the shell's plugin folder (it does not follow
# symlinks out of ~/.config, so copies are what hot-reload sees), and keep the
# list of installed files right.
set -euo pipefail
repo=$(cd "$(dirname "$0")/.." && pwd)
dest=${XDG_CONFIG_HOME:-$HOME/.config}/omarchy/plugins
source "$repo/plugins/winarchy-common/owned.sh"
owned_load
[[ -f $OWNED_LIST ]] || { echo "dev-sync.sh: run ./install.sh once first" >&2; exit 1; }
for dir in "$repo"/plugins/winarchy*; do owned_want_tree "$dir" "$dest/$(basename "$dir")"; done
owned_want "$repo/bin/winarchy" "$HOME/.local/bin/winarchy" 755
conflicts=$(owned_conflicts)
[[ -z $conflicts ]] || { printf 'dev-sync.sh: not Winarchy'"'"'s, left alone:\n%s\n' "$conflicts" >&2; exit 1; }
owned_apply
for path in "${!OWNED[@]}"; do
  if [[ $path == "$dest"/* && -z ${WANTED[$path]:-} ]]; then owned_drop "$path" "$dest"; fi
done
owned_save
