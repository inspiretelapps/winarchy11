import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.Commons as Commons
import "../winarchy-common"

// Desktop icons, Windows style, on a layer between the wallpaper and the
// windows: Home, This PC and Recycle Bin, then whatever is in ~/Desktop. A
// .desktop file there is an app shortcut, shown with its own name and icon.
// Click selects, double-click opens, drag moves an icon to another cell of
// the grid (and remembers it there), dropping a file on the Recycle Bin
// trashes it. Right click an icon for Open, Rename, Delete; right click the
// desktop for New folder, Refresh, Display settings and Personalize.
Item {
  id: root

  property var shell: null
  property var manifest: null

  Commons.Translations { id: tr; directory: Qt.resolvedUrl("i18n") }

  readonly property string home: Quickshell.env("HOME")
  readonly property string desktopDir: home + "/Desktop"
  readonly property string trashDir: home + "/.local/share/Trash/files"
  readonly property bool enabled: Prefs.get("showDesktopIcons") !== false

  // --------------------------------------------------------------- items
  property var files: []     // [{ name, path, dir, app, icon }]
  property bool trashFull: false

  function refresh() { listing.running = false; listing.running = true }
  Process {
    id: listing
    running: true
    command: ["sh", "-c", "d=\"$1\"; t=\"$2\"; [ -d \"$d\" ] && find \"$d\" -mindepth 1 -maxdepth 1 ! -name '.*' -printf '%y\\t%f\\n' | sort -k2"
      + "; for f in \"$d\"/*.desktop; do [ -f \"$f\" ] && awk -v f=\"${f##*/}\" '/^\\[/ { on = $0 == \"[Desktop Entry]\" } on && /^Name=/ { n = substr($0, 6) } on && /^Icon=/ { i = substr($0, 6) } END { print \"app\\t\" f \"\\t\" n \"\\t\" i }' \"$f\"; done"
      + "; printf 'trash\\t%s\\n' \"$(find \"$t\" -mindepth 1 -maxdepth 1 2>/dev/null | head -1 | wc -l)\"", "sh", root.desktopDir, root.trashDir]
    stdout: StdioCollector {
      onStreamFinished: {
        var out = []
        var byName = {}
        var lines = String(text).split("\n")
        for (var i = 0; i < lines.length; i++) {
          var p = lines[i].split("\t")
          if (p.length < 2) continue
          if (p[0] === "trash") { root.trashFull = p[1] === "1"; continue }
          if (p[0] === "app") {
            var shortcut = byName[p[1]]
            if (shortcut) { shortcut.app = true; shortcut.name = p[2] || p[1].replace(/\.desktop$/, ""); shortcut.icon = p[3] || "" }
            continue
          }
          byName[p[1]] = { key: "file:" + p[1], name: p[1], path: root.desktopDir + "/" + p[1], dir: p[0] === "d", app: false, icon: "" }
          out.push(byName[p[1]])
        }
        // Only when something changed: a new list draws every icon afresh,
        // which would end a drag or a rename halfway.
        if (JSON.stringify(out) !== JSON.stringify(root.files)) root.files = out
      }
    }
  }
  // Notice changes to ~/Desktop and the trash without polling hard.
  Timer { interval: 3000; repeat: true; running: root.enabled; onTriggered: { root.refresh(); wallpaper.check() } }

  // Label colour follows the wallpaper under the icons: white with a shadow
  // on dark pictures, as Windows does, and dark text on light ones, so the
  // names stay readable on the light ribbon wallpaper.
  property bool brightBehind: false
  QtObject {
    id: wallpaper
    property string path: ""
    function check() { if (!probe.running) probe.running = true }
  }
  Process {
    id: probe
    running: true
    command: ["sh", "-c", "readlink -f \"$HOME/.local/state/omarchy/current/background\""]
    stdout: StdioCollector {
      onStreamFinished: {
        var p = String(text).trim()
        if (p && p !== wallpaper.path) { wallpaper.path = p; luma.running = false; luma.running = true }
      }
    }
  }
  Process {
    id: luma
    // The wallpaper fills the screen centred (cover); measure the strip of it
    // where the icon columns sit.
    command: ["magick", wallpaper.path + "[0]", "-resize", "480x300^", "-gravity", "center", "-extent", "480x300",
              "-gravity", "northwest", "-crop", "64x300+0+0", "+repage", "-colorspace", "Gray", "-format", "%[fx:mean]", "info:"]
    stdout: StdioCollector { onStreamFinished: { var v = parseFloat(String(text)); if (!isNaN(v)) root.brightBehind = v > 0.55 } }
  }

  readonly property var items: {
    var special = [
      { key: "home", name: tr.t("Home"), special: "home", path: root.home },
      { key: "pc", name: tr.t("This PC"), special: "pc", path: "/" },
      { key: "trash", name: tr.t("Recycle Bin"), special: "trash", path: root.trashDir }
    ]
    return special.concat(root.files)
  }

  // ------------------------------------------------------------ positions
  property var positions: ({})
  FileView {
    id: posFile
    path: Quickshell.env("HOME") + "/.config/winarchy/desktop.json"
    printErrors: false
    watchChanges: true
    onLoaded: { try { root.positions = JSON.parse(text()).positions || {} } catch (e) { root.positions = {} } }
    onFileChanged: reload()
  }
  function savePositions() { posFile.setText(JSON.stringify({ positions: root.positions }, null, 1) + "\n") }

  readonly property real cellW: Win.px(78)
  readonly property real cellH: Win.px(92)

  // Each item's cell: its saved one if still free, else the next free cell
  // going down the columns, as Windows auto-arranges.
  function layout(rows) {
    var taken = {}
    var out = {}
    var list = root.items
    for (var i = 0; i < list.length; i++) {
      var p = root.positions[list[i].key]
      if (p && p.row < rows && !taken[p.col + ":" + p.row]) { out[list[i].key] = p; taken[p.col + ":" + p.row] = true }
    }
    var col = 0, row = 0
    for (var j = 0; j < list.length; j++) {
      if (out[list[j].key]) continue
      while (taken[col + ":" + row]) { row++; if (row >= rows) { row = 0; col++ } }
      out[list[j].key] = { col: col, row: row }
      taken[col + ":" + row] = true
    }
    return out
  }

  function open(item) {
    if (item.special === "pc") Quickshell.execDetached(["winarchy", "files", "pc"])
    else if (item.special === "home") Quickshell.execDetached(["winarchy", "files", root.home])
    else if (item.special === "trash") Quickshell.execDetached(["winarchy", "files", "trash"])
    else if (item.dir) Quickshell.execDetached(["winarchy", "files", item.path])
    else if (item.app) Quickshell.execDetached(["omarchy-launch-app", "--", "gio", "launch", item.path])
    else Quickshell.execDetached(["xdg-open", item.path])
  }
  function trash(paths) {
    if (!paths.length) return
    Quickshell.execDetached(["gio", "trash", "--"].concat(paths))
    refreshSoon.restart()
  }
  function rename(item, name) {
    name = String(name).trim()
    if (!name || name === item.name) return
    if (item.app) {
      // What shows is the name in the shortcut, so that is what changes.
      Quickshell.execDetached(["desktop-file-edit", "--set-name=" + name, item.path])
      refreshSoon.restart()
      return
    }
    if (name.indexOf("/") >= 0) return
    Quickshell.execDetached(["mv", "-n", "--", item.path, root.desktopDir + "/" + name])
    var p = root.positions[item.key]
    if (p) { var next = JSON.parse(JSON.stringify(root.positions)); next["file:" + name] = p; delete next[item.key]; root.positions = next; savePositions() }
    refreshSoon.restart()
  }
  function newItem(kind) {
    var base = kind === "folder" ? tr.t("New folder") : tr.t("New Text Document") + ".txt"
    Quickshell.execDetached(["sh", "-c",
      "d=\"$1\"; b=\"$2\"; k=\"$3\"; mkdir -p \"$d\"; n=\"$b\"; i=2; while [ -e \"$d/$n\" ]; do case $k in folder) n=\"$b ($i)\";; *) n=\"${b%.txt} ($i).txt\";; esac; i=$((i+1)); done; if [ $k = folder ]; then mkdir \"$d/$n\"; else : > \"$d/$n\"; fi",
      "sh", root.desktopDir, base, kind])
    refreshSoon.restart()
  }
  Timer { id: refreshSoon; interval: 300; onTriggered: root.refresh() }

  // Home, This PC and Recycle Bin come from the Win11 icon theme when it is
  // installed (Windows mode's icons); otherwise Fluent glyphs stand in.
  readonly property string winIcons: "file:///usr/share/icons/" + (Win.dark ? "Win11-dark" : "Win11")
  function iconFor(item) {
    if (item.special === "home") return winIcons + "/places/scalable/folder.svg"
    if (item.special === "pc") return winIcons + "/devices/scalable/computer.svg"
    if (item.special === "trash") return winIcons + "/places/scalable/" + (root.trashFull ? "user-trash-full.svg" : "user-trash.svg")
    if (item.app && item.icon) {
      if (item.icon.charAt(0) === "/") return "file://" + item.icon
      return Win.appIcon([item.icon]) || Quickshell.iconPath(item.icon, true)
    }
    return ""
  }

  // ------------------------------------------------------------------ UI
  Variants {
    model: root.enabled ? Quickshell.screens : []

    PanelWindow {
      id: deskWin
      required property var modelData
      screen: modelData
      anchors { top: true; bottom: true; left: true; right: true }
      color: "transparent"
      exclusionMode: ExclusionMode.Normal
      WlrLayershell.layer: WlrLayer.Bottom
      WlrLayershell.namespace: "winarchy-desktop"
      WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand

      // Only the first screen carries the icons, like Windows' main display.
      readonly property bool main: modelData === Quickshell.screens[0]
      readonly property int rows: Math.max(1, Math.floor((height - Win.px(16)) / root.cellH))
      readonly property var cells: root.layout(rows)
      property var selected: ({})
      property string renaming: ""

      function selectOnly(key) { var s = {}; if (key) s[key] = true; selected = s }

      Item {
        id: surface
        anchors.fill: parent
        focus: true
        Keys.onDeletePressed: {
          var paths = root.items.filter(function(i) { return deskWin.selected[i.key] && !i.special }).map(function(i) { return i.path })
          root.trash(paths)
        }
        Keys.onReturnPressed: root.items.filter(function(i) { return deskWin.selected[i.key] }).forEach(root.open)
        Keys.onPressed: function(e) {
          if (e.key === Qt.Key_F2) {
            var one = root.items.filter(function(i) { return deskWin.selected[i.key] && !i.special })[0]
            if (one) deskWin.renaming = one.key
          } else if (e.key === Qt.Key_F5) root.refresh()
        }

        MouseArea {
          anchors.fill: parent
          acceptedButtons: Qt.LeftButton | Qt.RightButton
          onPressed: function(m) {
            deskWin.selectOnly("")
            deskWin.renaming = ""
            surface.forceActiveFocus()
            if (m.button === Qt.RightButton) {
              desktopMenu.popup(surface, m.x, m.y, [
                { text: tr.t("Refresh"), icon: "arrow_clockwise", action: function() { root.refresh() } },
                { separator: true },
                { text: tr.t("New folder"), icon: "folder_add", action: function() { root.newItem("folder") } },
                { text: tr.t("New text document"), icon: "document_add", action: function() { root.newItem("text") } },
                { separator: true },
                { text: tr.t("Open in Terminal"), icon: "window", action: function() { Quickshell.execDetached(["omarchy-launch-terminal", "--working-directory=" + root.desktopDir]) } },
                { separator: true },
                { text: tr.t("Display settings"), icon: "desktop", action: function() { Quickshell.execDetached(["omarchy-shell", "shell", "toggle", "winarchy.settings", JSON.stringify({ page: "system", section: "display" })]) } },
                { text: tr.t("Personalize"), icon: "paint_brush", action: function() { Quickshell.execDetached(["omarchy-shell", "shell", "toggle", "winarchy.settings", JSON.stringify({ page: "personalization" })]) } }
              ])
            }
          }
        }

        Repeater {
          model: deskWin.main ? root.items : []
          delegate: Item {
            id: icon
            required property var modelData
            readonly property var cell: (deskWin.cells || {})[modelData.key] || { col: 0, row: 0 }
            readonly property bool isSelected: !!(deskWin.selected || {})[modelData.key]
            readonly property real homeX: Win.px(8) + cell.col * root.cellW
            readonly property real homeY: Win.px(8) + cell.row * root.cellH
            x: homeX
            y: homeY
            width: root.cellW
            height: root.cellH
            z: drag.active ? 10 : 0

            Drag.active: drag.active
            Drag.source: icon
            Drag.keys: ["winarchy-desktop-item"]
            Drag.hotSpot.x: width / 2
            Drag.hotSpot.y: Win.px(24)

            Rectangle {
              anchors.fill: parent
              anchors.margins: Win.px(2)
              radius: Win.radiusControl
              color: icon.isSelected ? Qt.rgba(Win.accent.r, Win.accent.g, Win.accent.b, 0.35)
                : hover.hovered || drop.containsDrag ? Qt.rgba(1, 1, 1, 0.18) : "transparent"
              border.width: icon.isSelected ? 1 : 0
              border.color: Qt.rgba(Win.accent.r, Win.accent.g, Win.accent.b, 0.7)
            }
            HoverHandler { id: hover }

            Image {
              id: img
              anchors.horizontalCenter: parent.horizontalCenter
              y: Win.px(6)
              width: Win.px(48); height: Win.px(48)
              sourceSize: Qt.size(96, 96)
              source: root.iconFor(icon.modelData)
              visible: source.toString() !== "" && status === Image.Ready
              asynchronous: true
              // Windows' user folder: a folder with the person on it.
              Image {
                visible: icon.modelData.special === "home" && status === Image.Ready
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                anchors.rightMargin: Win.px(4)
                anchors.bottomMargin: Win.px(5)
                width: Win.px(24); height: Win.px(24)
                sourceSize: Qt.size(48, 48)
                source: icon.modelData.special === "home" ? root.winIcons + "/places/scalable/user-identity.svg" : ""
              }
            }
            FileIcon {
              anchors.centerIn: img
              visible: !img.visible && !icon.modelData.special
              path: icon.modelData.path
              folder: !!icon.modelData.dir
              size: Win.px(44)
            }
            // Drawn stand-ins when the icon theme has none of its own.
            Item {
              anchors.centerIn: img
              width: Win.px(48); height: Win.px(48)
              visible: !img.visible && !!icon.modelData.special
              FluentIcon {
                anchors.centerIn: parent
                name: icon.modelData.special === "pc" ? "desktop" : icon.modelData.special === "trash" ? "delete" : "folder"
                filled: true
                size: Win.px(44)
                color: icon.modelData.special === "pc" ? "#4CC2FF" : icon.modelData.special === "trash" ? "#D0D7DE" : "#F8C13E"
              }
              FluentIcon {
                visible: icon.modelData.special === "home"
                anchors.centerIn: parent
                anchors.verticalCenterOffset: Win.px(3)
                name: "home"
                filled: true
                size: Win.px(18)
                color: "#8A5A00"
              }
            }
            Text {
              visible: deskWin.renaming !== icon.modelData.key
              anchors.top: img.bottom
              anchors.topMargin: Win.px(4)
              anchors.horizontalCenter: parent.horizontalCenter
              width: parent.width - Win.px(6)
              horizontalAlignment: Text.AlignHCenter
              textFormat: Text.PlainText
              text: icon.modelData.name
              wrapMode: Text.WrapAtWordBoundaryOrAnywhere
              maximumLineCount: icon.isSelected ? 4 : 2
              elide: Text.ElideRight
              color: root.brightBehind ? "#1B1B1B" : "white"
              layer.enabled: true
              layer.effect: MultiEffect {
                shadowEnabled: true
                shadowColor: root.brightBehind ? Qt.rgba(1, 1, 1, 0.9) : Qt.rgba(0, 0, 0, 0.85)
                shadowBlur: 0.35
                shadowHorizontalOffset: 0
                shadowVerticalOffset: root.brightBehind ? 0 : 1
              }
              font.family: Win.fontFamily
              font.pixelSize: Win.caption
            }
            Rectangle {
              visible: deskWin.renaming === icon.modelData.key
              anchors.top: img.bottom
              anchors.topMargin: Win.px(4)
              anchors.horizontalCenter: parent.horizontalCenter
              width: parent.width + Win.px(20)
              height: Win.px(24)
              color: Win.inputActive
              border.width: 1
              border.color: Win.accent
              TextInput {
                anchors.fill: parent
                anchors.margins: Win.px(3)
                horizontalAlignment: TextInput.AlignHCenter
                color: Win.text
                font.family: Win.fontFamily
                font.pixelSize: Win.caption
                onVisibleChanged: if (visible) {
                  text = icon.modelData.name
                  forceActiveFocus()
                  var dot = text.lastIndexOf(".")
                  select(0, dot > 0 && !icon.modelData.dir ? dot : text.length)
                }
                onAccepted: { root.rename(icon.modelData, text); deskWin.renaming = ""; surface.forceActiveFocus() }
                Keys.onEscapePressed: { deskWin.renaming = ""; surface.forceActiveFocus() }
              }
            }

            // Drop a file on the Recycle Bin to delete it, on a folder to move it in.
            DropArea {
              id: drop
              anchors.fill: parent
              keys: ["winarchy-desktop-item"]
              enabled: icon.modelData.special === "trash" || !!icon.modelData.dir
              onDropped: function(d) {
                var src = d.source && d.source.modelData
                if (!src || src.special || src === icon.modelData) return
                d.accept()
                if (icon.modelData.special === "trash") root.trash([src.path])
                else { Quickshell.execDetached(["mv", "-n", "--", src.path, icon.modelData.path + "/"]); refreshSoon.restart() }
              }
            }

            MouseArea {
              anchors.fill: parent
              acceptedButtons: Qt.LeftButton | Qt.RightButton
              onPressed: function(m) {
                surface.forceActiveFocus()
                if (m.modifiers & Qt.ControlModifier) {
                  var s = JSON.parse(JSON.stringify(deskWin.selected)); s[icon.modelData.key] = !s[icon.modelData.key]; deskWin.selected = s
                } else if (!icon.isSelected) deskWin.selectOnly(icon.modelData.key)
                if (m.button === Qt.RightButton) icon.openMenu(m.x, m.y)
              }
              onDoubleClicked: root.open(icon.modelData)
            }
            DragHandler {
              id: drag
              target: icon
              onActiveChanged: {
                if (active) return
                var dropped = icon.Drag.drop()
                if (dropped === Qt.IgnoreAction) {
                  // Snap to the nearest cell and keep it there.
                  var col = Math.max(0, Math.round((icon.x - Win.px(8)) / root.cellW))
                  var row = Math.max(0, Math.min(deskWin.rows - 1, Math.round((icon.y - Win.px(8)) / root.cellH)))
                  var next = JSON.parse(JSON.stringify(root.positions))
                  for (var k in deskWin.cells) {
                    var c = deskWin.cells[k]
                    if (k !== icon.modelData.key && c.col === col && c.row === row) {
                      // Swap with whatever sat there.
                      var mine = deskWin.cells[icon.modelData.key]
                      next[k] = { col: mine.col, row: mine.row }
                    }
                  }
                  next[icon.modelData.key] = { col: col, row: row }
                  root.positions = next
                  root.savePositions()
                }
                icon.x = Qt.binding(function() { return icon.homeX })
                icon.y = Qt.binding(function() { return icon.homeY })
              }
            }

            function openMenu(x, y) {
              var item = icon.modelData
              var rows = [{ text: tr.t("Open"), icon: "open", action: function() { root.open(item) } }]
              if (item.special === "trash") {
                rows.push({ text: tr.t("Empty Recycle Bin"), icon: "delete", danger: true, action: function() { Quickshell.execDetached(["gio", "trash", "--empty"]); refreshSoon.restart() } })
              } else if (!item.special) {
                if (!item.dir && /\.(png|jpe?g|webp|gif|bmp)$/i.test(item.path))
                  rows.push({ text: tr.t("Set as desktop background"), icon: "image", action: function() { Quickshell.execDetached(["omarchy-theme-bg-set", item.path]) } })
                rows.push({ separator: true })
                rows.push({ text: tr.t("Copy as path"), icon: "copy", action: function() { Quickshell.execDetached(["wl-copy", "--", item.path]) } })
                rows.push({ text: tr.t("Rename"), icon: "rename", shortcut: "F2", action: function() { deskWin.renaming = item.key } })
                rows.push({ text: tr.t("Delete"), icon: "delete", shortcut: "Del", action: function() { root.trash([item.path]) } })
              }
              itemMenu.popup(icon, x, y, rows)
            }
          }
        }
      }

      ContextMenu { id: desktopMenu; menuWidth: Win.px(240); above: false }
      ContextMenu { id: itemMenu; menuWidth: Win.px(220); above: false }
    }
  }
}
