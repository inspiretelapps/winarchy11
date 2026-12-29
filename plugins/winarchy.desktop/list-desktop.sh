#!/bin/bash
# What is on the desktop, for Desktop.qml: list-desktop.sh desktop-folder trash-folder
#
# Prints, tab separated: "f name" or another find type letter for each item, "app file name icon"
# for each shortcut, "trash 0|1", and "end" when the list is complete.
#
# Bounded, whatever is in the folder: at most MAX_ITEMS items and MAX_APPS
# shortcuts, 16 KB read of each shortcut, 256 characters kept of a name or
# icon, 512 KB printed, and 5 seconds.
MAX_ITEMS=500
MAX_APPS=200
if [[ -z ${WINARCHY_LIST_BOUNDED:-} ]]; then
  export WINARCHY_LIST_BOUNDED=1
  timeout -k 1 5 bash "$0" "$@" | head -c 524288
  exit
fi

desktop=$1 trash=$2
if [[ -d $desktop ]]; then
  items=$(find "$desktop" -mindepth 1 -maxdepth 1 ! -name '.*' ! -name $'*[\t\n]*' -printf '%y\t%f\n' 2>/dev/null | head -n "$MAX_ITEMS" | LC_ALL=C sort -k2)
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
printf 'end\t\n'
