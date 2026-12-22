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
LAUNCHER=$DATA/applications/omatask.desktop
GIT=(git -c user.name=Winarchy -c user.email=winarchy@localhost)

if [[ ! -d $SRC/.git ]]; then
  git clone https://github.com/FabianJ-L/omatask.git "$SRC"
else
  git -C "$SRC" fetch -q origin
fi
# The build before this one is kept as winarchy-local-previous.
if git -C "$SRC" rev-parse -q --verify winarchy-local >/dev/null; then
  git -C "$SRC" branch -f winarchy-local-previous winarchy-local
fi
# The upstream commit the patch is made for and tested with, written out in
# full: newer ones can break the patch, and nothing unreviewed gets built. One
# chain, so that a step that fails cannot let another version be built.
git -C "$SRC" checkout -q --detach 610a75517ba9792b9d1048208a9192b191218da7 &&
  "${GIT[@]}" -C "$SRC" am -q "$REPO/patches/omatask-winarchy.patch" &&
  (cd "$SRC" && ./bin/build) ||
  { echo "build-omatask: failed, nothing was installed" >&2; exit 1; }
git -C "$SRC" branch -f winarchy-local HEAD

install -Dm755 "$SRC/build/omatask" "$HOME/.local/bin/omatask"
install -Dm644 "$SRC/pkgbuild/omatask.svg" "$DATA/icons/hicolor/scalable/apps/omatask.svg"
# The launcher entry as upstream ships it; 'winarchy mode windows' derives the
# Task Manager entry from this copy, and Omarchy mode puts it back.
install -Dm644 "$SRC/pkgbuild/omatask.desktop" "$DATA/winarchy/omatask.desktop"
if [[ ! -f $LAUNCHER ]] || ! grep -q '^X-Winarchy=1' "$LAUNCHER"; then
  install -Dm644 "$SRC/pkgbuild/omatask.desktop" "$LAUNCHER"
fi
echo "OmaTask installed in ~/.local/bin. 'winarchy mode windows' makes it the Task Manager."
