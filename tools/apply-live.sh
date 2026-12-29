#!/bin/bash
# Put this checkout on the running desktop: the plugins, the winarchy command,
# and a shell restart (the shell keeps shared plugin code until then).
set -euo pipefail
repo=$(cd "$(dirname "$0")/.." && pwd)
"$repo/tools/dev-sync.sh"
install -m 755 "$repo/bin/winarchy" "$HOME/.local/bin/winarchy"
omarchy restart shell
