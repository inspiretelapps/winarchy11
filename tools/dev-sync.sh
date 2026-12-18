#!/bin/bash
# Copy the plugins into the shell's plugin folder (it does not follow
# symlinks out of ~/.config, so copies are what hot-reload sees).
set -euo pipefail
repo=$(cd "$(dirname "$0")/.." && pwd)
dest=${XDG_CONFIG_HOME:-$HOME/.config}/omarchy/plugins
for dir in "$repo"/plugins/winarchy*; do
  rsync -a --delete "$dir/" "$dest/$(basename "$dir")/"
done
