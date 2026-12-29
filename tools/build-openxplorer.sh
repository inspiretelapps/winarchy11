#!/bin/bash
# Build and install OpenXplorer (https://github.com/AKolenda/openxplorer,
# AGPL-3.0), the Windows 11 File Explorer lookalike Winarchy uses as its file
# manager. Upstream ships no ARM package, so this builds its own Arch
# PKGBUILD from a checkout, with a small Winarchy patch:
#   - the OPENXPLORER_DECORATION_LAYOUT variable, so it can draw Windows'
#     caption buttons on a desktop (Hyprland) that hides every app's own
#   - This PC and the Recycle Bin open from the command line
#   - Set as desktop background in a picture's right-click menu
#   - Recent files and Recent locations right below Gallery
#   - This PC's drives with Windows' colour pictures and blue bar
#   - pictures, videos and other files found by search have a preview
#
#   tools/build-openxplorer.sh
#
# Builds in a new folder under ~/.cache each time, removed afterwards, and
# installs the one package that build made. Needs cargo, python and gtk4; asks
# for your password to install the package.
set -euo pipefail

REPO=$(cd "$(dirname "$0")/.." && pwd)
CACHE=${XDG_CACHE_HOME:-$HOME/.cache}
mkdir -p "$CACHE"
WORK=$(mktemp -d "$CACHE/winarchy-openxplorer.XXXXXX")
trap 'rm -rf "$WORK"' EXIT
SRC=$WORK/openxplorer
BUILD=$WORK/package
# Whatever makepkg.conf says, everything stays in this build's folder.
export PKGDEST=$WORK/out SRCDEST=$BUILD SRCPKGDEST=$WORK/out BUILDDIR=$WORK/build
mkdir -p "$BUILD" "$PKGDEST" "$BUILDDIR"

# The commit is the upstream version the patch was made for and tested with.
# To move to a newer one, change it here and refresh patches/ if it conflicts.
# One chain, so nothing is built unless exactly that commit is checked out.
# The epoch makes this build newer than any AUR one, so a system update
# (yay -Sua) cannot replace it with upstream's and lose the patch.
git clone -q https://github.com/AKolenda/openxplorer.git "$SRC" &&
  cd "$SRC" &&
  git checkout -q --detach 1637b3b37a3267c958b9e07d3e5aef185d10916f &&
  git -c user.name=Winarchy -c user.email=winarchy@localhost am -q "$REPO/patches/openxplorer-winarchy.patch" &&
  python3 "$SRC/native/tools/source_archive.py" --output-directory "$BUILD" &&
  cp "$SRC/native/packaging/arch/PKGBUILD" "$BUILD/" &&
  cd "$BUILD" &&
  sed -i 's/^pkgrel=.*/&\nepoch=1/' PKGBUILD &&
  _app_id=io.winspace.Development makepkg --nocheck --nosign ||
  { echo "build-openxplorer.sh: could not build OpenXplorer" >&2; exit 1; }
# The new folder holds this build's package and no other.
packages=("$PKGDEST"/openxplorer-*.pkg.tar.*)
[[ ${#packages[@]} == 1 && -f ${packages[0]} ]] || { echo "build-openxplorer.sh: expected one package in $PKGDEST" >&2; exit 1; }
sudo pacman -U "${packages[0]}"
echo "OpenXplorer installed. 'winarchy mode windows' makes it the File Explorer."
