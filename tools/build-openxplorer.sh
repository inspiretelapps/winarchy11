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
#
#   tools/build-openxplorer.sh [checkout-dir]   (default ~/Apps/openxplorer)
#
# Needs cargo, python and gtk4; asks for your password to install the package.
set -euo pipefail

REPO=$(cd "$(dirname "$0")/.." && pwd)
SRC=${1:-$HOME/Apps/openxplorer}
BUILD=${SRC}-build

if [[ ! -d $SRC/.git ]]; then
  git clone https://github.com/AKolenda/openxplorer.git "$SRC"
fi
cd "$SRC"
git fetch -q origin
# The branch is rebuilt from upstream and this repo's patch each time, so an
# updated patch gets in. The one before is kept as winarchy-local-previous.
if git rev-parse -q --verify winarchy-local >/dev/null; then
  git branch -f winarchy-local-previous winarchy-local
fi
git checkout -q -B winarchy-local origin/main
git -c user.name=Winarchy -c user.email=winarchy@localhost am -q "$REPO/patches/openxplorer-winarchy.patch"

mkdir -p "$BUILD"
cd "$BUILD"
rm -f openxplorer-*.tar.gz
python3 "$SRC/native/tools/source_archive.py" --output-directory "$BUILD"
cp "$SRC/native/packaging/arch/PKGBUILD" .
# An epoch makes this build newer than any AUR one, so a system update
# (yay -Sua) cannot replace it with upstream's and lose the patch.
sed -i 's/^pkgrel=.*/&\nepoch=1/' PKGBUILD
_app_id=io.winspace.Development makepkg -f --nocheck
pkg=$(ls -t openxplorer-*.pkg.tar.* | grep -v '\.sig$' | head -1)
sudo pacman -U "$BUILD/$pkg"
echo "OpenXplorer installed. 'winarchy mode windows' makes it the File Explorer."
