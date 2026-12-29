#!/bin/bash
# Build and install OmaTask (https://github.com/FabianJ-L/omatask, MIT), the
# Qt task manager Winarchy uses as its Task Manager, with Winarchy's patch:
# app icons in the process list, solid Fluent surfaces (OMATASK_STYLE=fluent),
# light-mode controls and the core count on ARM.
#
#   tools/build-omatask.sh
#
# Builds in a new temporary folder and installs for you alone, into ~/.local: no
# password needed. An omatask there that is not Winarchy's build is left alone.
# Needs qt6-base, qt6-declarative and a compiler (base-devel).
set -euo pipefail

REPO=$(cd "$(dirname "$0")/.." && pwd)
DATA=${XDG_DATA_HOME:-$HOME/.local/share}
BIN=$HOME/.local/bin/omatask
# The patch adds the variable OMATASK_STYLE, so its name marks our build.
if [[ -L $BIN ]] || { [[ -e $BIN ]] && ! grep -q OMATASK_STYLE "$BIN"; }; then
  echo "build-omatask.sh: $BIN is not Winarchy's build; move it away to have this one" >&2
  exit 1
fi
SRC=$(mktemp -d)
trap 'rm -rf "$SRC"' EXIT

# The commit is the upstream version the patch was made for and tested with.
# To move to a newer one, change it here and refresh patches/ if it conflicts.
# One chain, so nothing is built unless exactly that commit is checked out.
git clone -q https://github.com/FabianJ-L/omatask.git "$SRC" &&
  cd "$SRC" &&
  git checkout -q --detach 610a75517ba9792b9d1048208a9192b191218da7 &&
  git -c user.name=Winarchy -c user.email=winarchy@localhost am -q "$REPO/patches/omatask-winarchy.patch" &&
  ./bin/build || { echo "build-omatask.sh: could not build OmaTask" >&2; exit 1; }
install -Dm755 build/omatask "$HOME/.local/bin/omatask"
install -Dm644 pkgbuild/omatask.svg "$DATA/icons/hicolor/scalable/apps/omatask.svg"
# The launcher entry as upstream ships it; 'winarchy mode windows' derives the
# Task Manager entry from this copy, and Omarchy mode puts it back.
install -Dm644 pkgbuild/omatask.desktop "$DATA/winarchy/omatask.desktop"
if ! grep -qs '^X-Winarchy=1' "$DATA/applications/omatask.desktop"; then
  install -Dm644 pkgbuild/omatask.desktop "$DATA/applications/omatask.desktop"
fi
echo "OmaTask installed in ~/.local/bin. 'winarchy mode windows' makes it the Task Manager."
