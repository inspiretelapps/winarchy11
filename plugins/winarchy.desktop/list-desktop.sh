#!/bin/bash
# What is on the desktop, for Desktop.qml: list-desktop.sh desktop-folder trash-folder
#
# Prints, tab separated: "f name" or another find type letter for each item, "app file name icon"
# for each shortcut, and "trash 0|1".
#
# Bounded, whatever is in the folder: at most MAX_ITEMS items and MAX_APPS
# shortcuts, 16 KB read of each shortcut and 256 characters kept of a name or
# icon. Desktop.qml runs it with a limit on time and output. Fails when the
# folder cannot be read.
MAX_ITEMS=500
MAX_APPS=200

desktop=$1 trash=$2
if [[ -d $desktop ]]; then
  items=$(find "$desktop" -mindepth 1 -maxdepth 1 ! -name '.*' ! -name $'*[\t\n]*' -printf '%y\t%f\n' 2>/dev/null | head -n "$MAX_ITEMS" | LC_ALL=C sort -k2
    found=${PIPESTATUS[0]}; (( found == 0 || found == 141 ))) || exit 1 # 141: cut off by head
  [[ -n $items ]] && printf '%s\n' "$items"
  apps=0
  while IFS=$'\t' read -r _ name; do
    [[ $name == *.desktop && -f $desktop/$name ]] || continue
    (( ++apps > MAX_APPS )) && break
    head -c 16384 -- "$desktop/$name" 2>/dev/null | tr -d '\0' | WINARCHY_FILE=$name awk '
      /^\[/ { on = $0 == "[Desktop Entry]" }
      on && /^Name=/ { n = substr($0, 6, 256) }
      on && /^Icon=/ { i = substr($0, 6, 256) }
      END { gsub(/\t/, " ", n); gsub(/\t/, " ", i); print "app\t" ENVIRON["WINARCHY_FILE"] "\t" n "\t" i }'
  done <<<"$items"
fi
printf 'trash\t%s\n' "$(find "$trash" -mindepth 1 -maxdepth 1 -printf x -quit 2>/dev/null | wc -c)"
