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
else
  git -C "$SRC" fetch -q origin
fi
# The build before this one is kept as winarchy-local-previous.
if git -C "$SRC" rev-parse -q --verify winarchy-local >/dev/null; then
  git -C "$SRC" branch -f winarchy-local-previous winarchy-local
fi
mkdir -p "$BUILD"
rm -f "$BUILD"/openxplorer-*.tar.gz

# The upstream commit the patch is made for and tested with (2.1.7), written
# out in full: newer ones can break the patch, and nothing unreviewed gets
# built. One chain, so that a step that fails cannot let another version be
# built. The epoch makes this build newer than any AUR one, so a system update
# (yay -Sua) cannot replace it with upstream's and lose the patch.
git -C "$SRC" checkout -q --detach 54973ef02a40e2c087a3e53212963752a7cc9c02 &&
  git -C "$SRC" -c user.name=Winarchy -c user.email=winarchy@localhost am -q "$REPO/patches/openxplorer-winarchy.patch" &&
  python3 "$SRC/native/tools/source_archive.py" --output-directory "$BUILD" &&
  cp "$SRC/native/packaging/arch/PKGBUILD" "$BUILD/PKGBUILD" &&
  sed -i 's/^pkgrel=.*/&\nepoch=1/' "$BUILD/PKGBUILD" &&
  (cd "$BUILD" && _app_id=io.winspace.Development makepkg -f --nocheck) ||
  { echo "build-openxplorer: failed, nothing was installed" >&2; exit 1; }
git -C "$SRC" branch -f winarchy-local HEAD

cd "$BUILD"
pkg=$(ls -t openxplorer-*.pkg.tar.* | grep -v '\.sig$' | head -1)
sudo pacman -U "$BUILD/$pkg"
echo "OpenXplorer installed. 'winarchy mode windows' makes it the File Explorer."
