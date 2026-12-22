#!/bin/bash
# Show one Winarchy panel (or the desktop icons) on screen from a throwaway Quickshell
# (fresh code, no effect on the running shell), screenshot it, and print the
# QML warnings it logged.
#   tools/look-overlay.sh <plugins/winarchy.start> [payload-json] [out.png] [hold-seconds] [js-after-open]
set -uo pipefail
plugin=$(realpath "$1"); payload=${2:-'{}'}; out=${3:-/tmp/look-overlay.png}; hold=${4:-1.4}; after=${5:-}
repo=$(cd "$(dirname "$0")/.." && pwd)
case $(basename "$plugin") in
  winarchy.start) entry=Start.qml ;;
  winarchy.quicksettings) entry=QuickSettings.qml ;;
  winarchy.notifcenter) entry=NotifCenter.qml ;;
  winarchy.taskview) entry=TaskView.qml ;;
  winarchy.settings) entry=Settings.qml ;;
  winarchy.desktop) entry=Desktop.qml ;;
  *) echo "not a panel: $plugin" >&2; exit 1 ;;
esac
work=$(mktemp -d); trap 'rm -rf "$work"' EXIT
mkdir -p "$work/config/wa"
for item in "$OMARCHY_PATH"/shell/*; do
  [[ $(basename "$item") == shell.qml ]] || ln -s "$item" "$work/config/$(basename "$item")"
done
cp -r "$repo/plugins/winarchy-common" "$work/config/wa/"
cp -r "$plugin" "$work/config/wa/$(basename "$plugin")"
url="file://$work/config/wa/$(basename "$plugin")/$entry"
cat > "$work/config/shell.qml" <<QML
import QtQuick
import Quickshell
ShellRoot {
  id: root
  property var item
  property int step: 0
  QtObject {
    id: fakeShell
    property var appLibrary: null
    function hide(id) { console.log("LOOK_HIDE " + id) }
    function toggle(id, p) { console.log("LOOK_TOGGLE " + id + " " + p); return true }
    function summon(id, p) { console.log("LOOK_SUMMON " + id + " " + p); return true }
  }
  Timer {
    interval: 500; repeat: true; running: true
    onTriggered: {
      if (root.step === 0) {
        var c = Qt.createComponent("$url")
        if (c.status !== Component.Ready) { console.log("LOOK_ERROR " + c.errorString()); Qt.quit(); return }
        root.item = c.createObject(null, { shell: fakeShell, manifest: null })
        if (!root.item) { console.log("LOOK_ERROR create: " + c.errorString()); Qt.quit(); return }
        if (typeof root.item.open === "function") root.item.open('$payload')
      } else if (root.step === 1) {
        try { $after } catch (e) { console.log("LOOK_ERROR after: " + e) }
        console.log("LOOK_READY")
      }
      root.step++
    }
  }
}
QML
QT_QPA_PLATFORMTHEME= QT_STYLE_OVERRIDE= timeout 30 quickshell -p "$work/config" --no-color >"$work/log" 2>&1 </dev/null &
qpid=$!
for _ in {1..40}; do grep -qE "LOOK_READY|LOOK_ERROR" "$work/log" 2>/dev/null && break; sleep 0.25; done
sleep "$hold"
mon=$(hyprctl monitors -j | jq -r '.[] | select(.focused) | .name')
grim -o "$mon" "$out"
kill $qpid 2>/dev/null; wait $qpid 2>/dev/null
grep -E "WARN|ERROR|LOOK_|DBG" "$work/log" | grep -vE "outside of the config|Cannot open: file://.*/\.face|LOOK_READY" | sed "s#$work/config/wa/##g" | sort -u | head -30
echo "screenshot: $out"
