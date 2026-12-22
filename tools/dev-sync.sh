#!/bin/bash
# Copy this checkout into the shell's plugin folder (it does not follow
# symlinks out of ~/.config, so a copy is what hot-reload sees).
set -euo pipefail
repo=$(cd "$(dirname "$0")/.." && pwd)
dest=${XDG_CONFIG_HOME:-$HOME/.config}/omarchy/plugins/io.github.inspiretelapps.winarchy
[[ ! -d $dest/.git ]] || { echo "dev-sync: $dest is a git checkout of its own; remove the plugin first" >&2; exit 1; }
rsync -a --delete --exclude=/.git --exclude=/docs/screenshots "$repo/" "$dest/"
