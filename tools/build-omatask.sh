#!/bin/bash
# Build and install OmaTask (https://github.com/FabianJ-L/omatask, MIT), the
# Qt task manager Winarchy uses as its Task Manager, with Winarchy's patch:
# app icons in the process list, solid Fluent surfaces (OMATASK_STYLE=fluent),
# light-mode controls and the core count on ARM.
#
#   tools/build-omatask.sh [checkout-dir]   (default ~/Apps/omatask)
#
# Installs for you alone, into ~/.local: no password needed. Needs qt6-base,
# qt6-declarative and a compiler (base-devel).
set -euo pipefail

REPO=$(cd "$(dirname "$0")/.." && pwd)
SRC=${1:-$HOME/Apps/omatask}
DATA=${XDG_DATA_HOME:-$HOME/.local/share}
GIT=(git -c user.name=Winarchy -c user.email=winarchy@localhost)

if [[ ! -d $SRC/.git ]]; then
  git clone https://github.com/FabianJ-L/omatask.git "$SRC"
fi
cd "$SRC"
git fetch -q origin
# Rebuilt from upstream and this repo's patch each time, so an updated patch
# gets in. The one before is kept as winarchy-local-previous.
if git rev-parse -q --verify winarchy-local >/dev/null; then
  git branch -f winarchy-local-previous winarchy-local
fi
git checkout -q -B winarchy-local origin/HEAD
"${GIT[@]}" am -q "$REPO/patches/omatask-winarchy.patch"

./bin/build
install -Dm755 build/omatask "$HOME/.local/bin/omatask"
install -Dm644 pkgbuild/omatask.svg "$DATA/icons/hicolor/scalable/apps/omatask.svg"
# The launcher entry as upstream ships it; 'winarchy mode windows' derives the
# Task Manager entry from this copy, and Omarchy mode puts it back.
install -Dm644 pkgbuild/omatask.desktop "$DATA/winarchy/omatask.desktop"
target=$DATA/applications/omatask.desktop
if [[ ! -f $target ]] || ! grep -q '^X-Winarchy=1' "$target"; then
  install -Dm644 pkgbuild/omatask.desktop "$target"
fi
echo "OmaTask installed in ~/.local/bin. 'winarchy mode windows' makes it the Task Manager."
