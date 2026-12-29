#!/bin/bash
# Build and install the Win11 icon theme
# (https://github.com/yeyushengfan258/Win11-icon-theme, GPL-3.0) from its AUR
# recipe. Both the recipe and the icons it packages are fixed at the versions
# Winarchy was checked with; the recipe alone would take whatever is newest.
#
#   tools/build-win11-icons.sh
#
# Needs base-devel; asks for your password to install the package.
set -euo pipefail

RECIPE=b2298272a5afd1f66dd3dcdc9bcf0ef343a498c6
ICONS=a5b460a407da143b32f19a503d7fcebb3edf2371

BUILD=$(mktemp -d)
trap 'rm -rf "$BUILD"' EXIT
# Everything this build reads and writes stays in its own new folder.
export PKGDEST=$BUILD/out SRCDEST=$BUILD/src BUILDDIR=$BUILD/build SRCPKGDEST=$BUILD/out
mkdir -p "$PKGDEST" "$SRCDEST" "$BUILDDIR"
# One chain, so nothing is built unless exactly those commits are used.
git clone -q https://aur.archlinux.org/win11-icon-theme-git.git "$BUILD/recipe" &&
  cd "$BUILD/recipe" &&
  git checkout -q --detach "$RECIPE" &&
  sed -i "s|^source=(\"git+\${url}.git\")\$|source=(\"git+\${url}.git#commit=$ICONS\")|" PKGBUILD &&
  grep -qF "#commit=$ICONS\")" PKGBUILD &&
  makepkg -s --noconfirm --nosign ||
  { echo "build-win11-icons.sh: could not build the icon theme" >&2; exit 1; }
# The new folder holds this build's package and no other.
packages=("$PKGDEST"/win11-icon-theme-git-*.pkg.tar.*)
[[ ${#packages[@]} == 1 && -f ${packages[0]} ]] || { echo "build-win11-icons.sh: expected one package in $PKGDEST" >&2; exit 1; }
sudo pacman -U "${packages[0]}"
