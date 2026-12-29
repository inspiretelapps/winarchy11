import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Widgets
import qs.Commons as Commons
import qs.Ui
import "../winarchy-common"

// Windows 11 Task View (Win + Tab): live thumbnails of the windows on the
// current desktop over a blurred backdrop, and a strip of desktops along the
// bottom. Desktops are Omarchy's workspaces on this display (its own block of
// ten), so Super + 1..0 and Task View agree. Hover a desktop to see its
// windows; drag a window onto one to move it there.
Item {
  id: root

  property var shell: null
  property var manifest: null
  property bool opened: false

  readonly property string pluginId: (root.manifest && root.manifest.id) || "winarchy.taskview"

  Commons.Translations { id: tr; directory: Qt.resolvedUrl("i18n") }

  function open(payloadJson) {
    Hyprland.refreshToplevels()
    Hyprland.refreshWorkspaces()
    root.hoverDesktop = 0
    root.selected = -1
    root.renaming = 0
    root.opened = true
    stackProc.running = true
  }
  function close() { root.opened = false }
  function dismiss() {
    root.close()
    if (root.shell && typeof root.shell.hide === "function") root.shell.hide(root.pluginId)
  }

  // ------------------------------------------------------------ desktops
  readonly property int currentWs: Wm.currentWorkspaceId()
  readonly property int blockStart: currentWs >= 1 ? Math.floor((currentWs - 1) / 10) * 10 + 1 : 1
  readonly property int currentDesktop: currentWs >= 1 ? currentWs - blockStart + 1 : 1
  property int extraDesktops: 0
  readonly property int desktopCount: {
    var highest = currentDesktop
    var list = Hyprland.workspaces.values
    for (var i = 0; i < list.length; i++) {
      var id = list[i].id
      if (id >= blockStart && id < blockStart + 10) highest = Math.max(highest, id - blockStart + 1)
    }
    return Math.min(10, Math.max(highest, Number(Prefs.get("desktopCount")) || 1) + extraDesktops)
  }
  property int hoverDesktop: 0
  readonly property int shownDesktop: hoverDesktop > 0 ? hoverDesktop : currentDesktop

  function desktopName(k) {
    var names = Prefs.get("desktopNames") || {}
    return names[String(k)] || tr.t("desktop").arg(k)
  }
  function renameDesktop(k, name) {
    var names = JSON.parse(JSON.stringify(Prefs.get("desktopNames") || {}))
    if (name && name.trim()) names[String(k)] = name.trim()
    else delete names[String(k)]
    Prefs.set("desktopNames", names)
  }
  function switchTo(k) {
    root.dismiss()
    Hyprland.dispatch("hl.dsp.focus({ workspace = \"" + (blockStart + k - 1) + "\" })")
  }
  function newDesktop() {
    if (desktopCount >= 10) return
    Prefs.set("desktopCount", desktopCount + 1)
  }
  function moveWindow(address, k) {
    var a = Wm.addr(address)
    if (!a) return
    if (k > desktopCount) Prefs.set("desktopCount", Math.min(10, k))
    Hyprland.dispatch("hl.dsp.window.move({ workspace = \"" + (blockStart + k - 1) + "\", follow = false, window = \"address:" + a + "\" })")
    Qt.callLater(Hyprland.refreshToplevels)
    stackProc.running = true
  }
  // Closing a desktop moves its windows onto its neighbour and pulls the
  // desktops after it down by one, as Windows does.
  function removeDesktop(k) {
    if (desktopCount <= 1) return
    var target = k > 1 ? k - 1 : 2
    var tops = Hyprland.toplevels.values
    for (var i = 0; i < tops.length; i++) {
      var ws = tops[i].workspace
      if (!ws) continue
      var d = ws.id - blockStart + 1
      if (d === k) moveWindow(tops[i].address, target)
    }
    for (var j = 0; j < tops.length; j++) {
      var w2 = tops[j].workspace
      if (!w2) continue
      var d2 = w2.id - blockStart + 1
      if (d2 > k && d2 <= 10) moveWindow(tops[j].address, d2 - 1)
    }
    var names = JSON.parse(JSON.stringify(Prefs.get("desktopNames") || {}))
    var next = {}
    for (var key in names) {
      var n = Number(key)
      if (n < k) next[key] = names[key]
      else if (n > k) next[String(n - 1)] = names[key]
    }
    Prefs.set("desktopNames", next)
    Prefs.set("desktopCount", Math.max(1, desktopCount - 1))
    if (currentDesktop >= k && currentDesktop > 1)
      Hyprland.dispatch("hl.dsp.focus({ workspace = \"" + (blockStart + currentDesktop - 2) + "\" })")
  }

  // ------------------------------------------------------------- windows
  function windowsOf(k) {
    var out = []
    var tops = Hyprland.toplevels.values
    var wsId = blockStart + k - 1
    for (var i = 0; i < tops.length; i++) {
      var t = tops[i]
      if (!t.wayland || !t.workspace) continue
      var ipc = t.lastIpcObject || {}
      var minimized = Wm.isMinimized(t)
      var tags = ipc.tags || []
      if (minimized) {
        if (tags.indexOf("omarchy-minimized-from-" + wsId) < 0) continue
      } else if (t.workspace.id !== wsId) continue
      out.push({ address: t.address, title: t.title || t.wayland.title || "", appId: t.wayland.appId || "", toplevel: t.wayland,
                 minimized: minimized, w: ipc.size ? ipc.size[0] : 16, h: ipc.size ? ipc.size[1] : 10,
                 focusHistory: ipc.focusHistoryID !== undefined ? ipc.focusHistoryID : 99 })
    }
    out.sort(function(a, b) { return a.focusHistory - b.focusHistory })
    return out
  }
  // The windows to draw on a desktop's preview: what one would see there, so
  // not the minimized ones, nor the tabs behind the front one of a group.
  function visibleOn(k) {
    var wsId = blockStart + k - 1
    return Hyprland.toplevels.values.filter(function(t) {
      return t.wayland && t.workspace && t.workspace.id === wsId && !(t.lastIpcObject || {}).hidden
    })
  }
  // address -> place in Hyprland's stacking order, which is the order hyprctl
  // lists windows in; Quickshell's own list does not keep it.
  property var stacking: ({})
  Bounded {
    id: stackProc
    argv: ["hyprctl", "clients", "-j"]
    maxBytes: 1048576
    seconds: 3
    onOutput: function(text) {
      var order = {}
      try { JSON.parse(text).forEach(function(c, i) { order[c.address] = i + 1 }) } catch (e) { return }
      root.stacking = order
    }
  }
  readonly property var windows: { Hyprland.toplevels.values.length; return windowsOf(shownDesktop) }

  function iconFor(appId) {
    var e = DesktopEntries.heuristicLookup(appId)
    var own = Win.appIcon([e ? e.icon : appId])
    if (own) return own
    var p = Quickshell.iconPath(e ? e.icon : appId, true)
    return p.length > 0 ? p : Quickshell.iconPath("application-x-executable", true)
  }

  property int selected: -1
  property int renaming: 0

  OverlayWindow {
    id: win
    shown: root.opened
    exclusionMode: ExclusionMode.Normal
    shownKeyboardFocus: WlrKeyboardFocus.Exclusive
    WlrLayershell.namespace: "winarchy-taskview"

    Rectangle {
      id: backdrop
      anchors.fill: parent
      color: Win.dark ? Qt.rgba(0.08, 0.08, 0.08, 0.62) : Qt.rgba(0.93, 0.93, 0.93, 0.6)
      opacity: root.opened ? 1 : 0
      Behavior on opacity { NumberAnimation { duration: Win.duration(160) } }
      focus: true

      Keys.onEscapePressed: root.dismiss()
      Keys.onPressed: function(e) {
        var n = root.windows.length
        if (n === 0) return
        if (e.key === Qt.Key_Right || e.key === Qt.Key_Tab) { root.selected = (root.selected + 1) % n; e.accepted = true }
        else if (e.key === Qt.Key_Left || e.key === Qt.Key_Backtab) { root.selected = (root.selected - 1 + n) % n; e.accepted = true }
        else if (e.key === Qt.Key_Down) { root.selected = Math.min(n - 1, root.selected + grid.cols); e.accepted = true }
        else if (e.key === Qt.Key_Up) { root.selected = Math.max(0, root.selected - grid.cols); e.accepted = true }
        else if ((e.key === Qt.Key_Return || e.key === Qt.Key_Enter) && root.selected >= 0) {
          var w = root.windows[root.selected]
          root.dismiss(); Wm.activate(w.address, w.minimized); e.accepted = true
        } else if (e.key === Qt.Key_Delete && root.selected >= 0) { Wm.close(root.windows[root.selected].address); e.accepted = true }
      }

      MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: root.dismiss()
      }

      // -------------------------------------------------- thumbnail grid
      Item {
        id: grid
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: strip.top
        anchors.margins: Win.px(48)
        anchors.bottomMargin: Win.px(24)

        readonly property int n: root.windows.length
        readonly property real gap: Win.px(24)
        readonly property real labelH: Win.px(36)
        // The arrangement whose tiles come out largest.
        readonly property var layout: {
          var best = { cols: 1, rows: 1, w: 0 }
          for (var rows = 1; rows <= Math.max(1, n); rows++) {
            var cols = Math.ceil(n / rows)
            var cw = (width - (cols - 1) * gap) / cols
            var ch = (height - (rows - 1) * gap) / rows - labelH
            var w = Math.min(cw, ch * 16 / 10, Win.px(420))
            if (w > best.w) best = { cols: cols, rows: rows, w: w }
          }
          return best
        }
        readonly property int cols: layout.cols
        readonly property real tileW: layout.w
        readonly property real tileH: tileW * 10 / 16 + labelH

        Label {
          visible: grid.n === 0
          anchors.centerIn: parent
          text: tr.t("noWindows")
          secondary: true
          font.pixelSize: Win.bodyLarge
        }

        Flow {
          anchors.centerIn: parent
          width: Math.min(parent.width, grid.cols * grid.tileW + (grid.cols - 1) * grid.gap)
          spacing: grid.gap
          Repeater {
            model: root.windows
            delegate: Item {
              id: tile
              required property var modelData
              required property int index
              width: grid.tileW
              height: grid.tileH
              readonly property bool lit: root.selected === index || mouse.containsMouse

              opacity: root.opened ? 1 : 0
              scale: root.opened ? 1 : 0.96
              Behavior on opacity { NumberAnimation { duration: Win.duration(180) } }
              Behavior on scale { NumberAnimation { duration: Win.duration(200); easing.type: Easing.Bezier; easing.bezierCurve: Win.decelerate } }

              Drag.active: dragArea.active
              Drag.source: tile
              Drag.keys: ["winarchy-window"]
              Drag.hotSpot.x: width / 2
              Drag.hotSpot.y: height / 2
              property string address: modelData.address

              Rectangle {
                id: frame
                anchors.fill: parent
                radius: Win.radiusOverlay
                color: tile.lit ? (Win.dark ? Qt.rgba(1, 1, 1, 0.10) : Qt.rgba(1, 1, 1, 0.75)) : "transparent"
                border.width: root.selected === tile.index ? 2 : 0
                border.color: Win.text
                Behavior on color { ColorAnimation { duration: Win.duration(100) } }
              }

              Image {
                id: appIcon
                x: Win.px(10)
                y: (grid.labelH - height) / 2
                width: Win.px(16); height: Win.px(16)
                sourceSize: Qt.size(32, 32)
                source: root.iconFor(tile.modelData.appId)
              }
              Label {
                anchors.left: appIcon.right
                anchors.leftMargin: Win.px(8)
                anchors.right: closeButton.left
                anchors.rightMargin: Win.px(4)
                anchors.verticalCenter: appIcon.verticalCenter
                text: tile.modelData.title
                font.pixelSize: Win.caption
              }
              Rectangle {
                id: closeButton
                visible: tile.lit
                anchors.right: parent.right
                anchors.rightMargin: Win.px(4)
                y: (grid.labelH - height) / 2
                width: Win.px(28); height: Win.px(28)
                radius: Win.radiusControl
                color: closeMouse.containsMouse ? Win.closeHover : "transparent"
                FluentIcon { anchors.centerIn: parent; name: "dismiss"; size: Win.px(12); color: closeMouse.containsMouse ? "white" : Win.text }
                MouseArea { id: closeMouse; anchors.fill: parent; hoverEnabled: true; onClicked: Wm.close(tile.modelData.address) }
                z: 2
              }

              Item {
                id: shot
                x: Win.px(6)
                y: grid.labelH
                width: parent.width - Win.px(12)
                height: parent.height - grid.labelH - Win.px(6)
                ScreencopyView {
                  id: copy
                  anchors.centerIn: parent
                  readonly property real srcW: hasContent && sourceSize.width > 0 ? sourceSize.width : tile.modelData.w
                  readonly property real srcH: hasContent && sourceSize.height > 0 ? sourceSize.height : tile.modelData.h
                  readonly property real fit: Math.min(parent.width / srcW, parent.height / srcH)
                  width: Math.max(1, srcW * fit)
                  height: Math.max(1, srcH * fit)
                  captureSource: root.opened ? tile.modelData.toplevel : null
                  live: root.opened
                  paintCursor: false
                  constraintSize: Qt.size(Math.ceil(parent.width), Math.ceil(parent.height))
                  layer.enabled: true
                  Rectangle {
                    visible: !copy.hasContent
                    anchors.fill: parent
                    radius: Win.radiusControl
                    color: Win.solid
                    Image {
                      anchors.centerIn: parent
                      width: Win.px(48); height: Win.px(48)
                      sourceSize: Qt.size(96, 96)
                      source: root.iconFor(tile.modelData.appId)
                    }
                  }
                }
              }

              MouseArea {
                id: mouse
                anchors.fill: parent
                hoverEnabled: true
                acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
                onEntered: root.selected = -1
                onClicked: function(m) {
                  if (m.button === Qt.MiddleButton) { Wm.close(tile.modelData.address); return }
                  if (m.button === Qt.RightButton) {
                    var rows = []
                    for (var k = 1; k <= root.desktopCount; k++) {
                      if (k === root.shownDesktop) continue
                      (function(d) { rows.push({ text: tr.t("moveTo").arg(root.desktopName(d)), icon: "arrow_move", action: function() { root.moveWindow(tile.modelData.address, d) } }) })(k)
                    }
                    if (root.desktopCount < 10)
                      rows.push({ text: tr.t("moveToNew"), icon: "add", action: function() { root.moveWindow(tile.modelData.address, root.desktopCount + 1) } })
                    rows.push({ separator: true })
                    rows.push({ text: tr.t("close"), icon: "dismiss", action: function() { Wm.close(tile.modelData.address) } })
                    menu.popup(tile, m.x, m.y, rows)
                    return
                  }
                  root.dismiss()
                  if (root.hoverDesktop > 0 && root.hoverDesktop !== root.currentDesktop) root.switchTo(root.hoverDesktop)
                  Wm.activate(tile.modelData.address, tile.modelData.minimized)
                }
              }
              // Drag onto a desktop in the strip to move the window there.
              property real homeX: 0
              property real homeY: 0
              DragHandler {
                id: dragArea
                target: tile
                onActiveChanged: {
                  if (active) { tile.homeX = tile.x; tile.homeY = tile.y; tile.z = 10 }
                  else { tile.Drag.drop(); tile.x = tile.homeX; tile.y = tile.homeY; tile.z = 0 }
                }
              }
            }
          }
        }
      }

      // ------------------------------------------------- desktops strip
      Rectangle {
        id: strip
        anchors.bottom: parent.bottom
        anchors.horizontalCenter: parent.horizontalCenter
        width: desktopRow.width + Win.px(24)
        height: Win.px(150)
        radius: Win.radiusOverlay
        // The previews have the shape of the display, so windows fit on them
        // as they do on the desktop.
        readonly property real screenX: win.screen ? win.screen.x : 0
        readonly property real screenY: win.screen ? win.screen.y : 0
        readonly property real screenW: win.screen && win.screen.width > 0 ? win.screen.width : 1920
        readonly property real screenH: win.screen && win.screen.height > 0 ? win.screen.height : 1080
        readonly property real previewH: Win.px(96)
        readonly property real previewW: Math.round(previewH * screenW / screenH)
        color: Win.dark ? Qt.rgba(0.17, 0.17, 0.17, 0.85) : Qt.rgba(0.97, 0.97, 0.97, 0.85)
        border.width: 1
        border.color: Win.stroke
        opacity: root.opened ? 1 : 0
        anchors.bottomMargin: root.opened ? Win.px(16) : 0
        Behavior on opacity { NumberAnimation { duration: Win.duration(180) } }
        MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }

        Row {
          id: desktopRow
          anchors.centerIn: parent
          spacing: Win.px(12)
          Repeater {
            model: root.desktopCount
            delegate: Item {
              id: desk
              required property int index
              readonly property int desktop: index + 1
              readonly property bool current: desktop === root.currentDesktop
              width: strip.previewW
              height: Win.px(126)

              DropArea {
                anchors.fill: parent
                keys: ["winarchy-window"]
                onDropped: function(d) { if (d.source && d.source.address) root.moveWindow(d.source.address, desk.desktop) }
              }

              Item {
                id: deskHead
                width: parent.width
                height: Win.px(26)
                Label {
                  visible: root.renaming !== desk.desktop
                  anchors.left: parent.left
                  anchors.leftMargin: Win.px(4)
                  anchors.right: deskClose.left
                  anchors.verticalCenter: parent.verticalCenter
                  text: root.desktopName(desk.desktop)
                  font.pixelSize: Win.caption
                  strong: desk.current
                }
                Rectangle {
                  visible: root.renaming === desk.desktop
                  anchors.fill: parent
                  radius: Win.radiusControl
                  color: Win.inputActive
                  border.width: 1
                  border.color: Win.accent
                  TextInput {
                    id: renameInput
                    anchors.fill: parent
                    anchors.leftMargin: Win.px(6)
                    verticalAlignment: TextInput.AlignVCenter
                    color: Win.text
                    font.family: Win.fontFamily
                    font.pixelSize: Win.caption
                    onVisibleChanged: if (visible) { text = root.desktopName(desk.desktop); forceActiveFocus(); selectAll() }
                    onAccepted: { root.renameDesktop(desk.desktop, text); root.renaming = 0; backdrop.forceActiveFocus() }
                    Keys.onEscapePressed: { root.renaming = 0; backdrop.forceActiveFocus() }
                  }
                }
                Rectangle {
                  id: deskClose
                  visible: deskMouse.containsMouse && root.desktopCount > 1 && root.renaming !== desk.desktop
                  anchors.right: parent.right
                  anchors.verticalCenter: parent.verticalCenter
                  width: Win.px(22); height: Win.px(22)
                  radius: Win.radiusControl
                  color: deskCloseMouse.containsMouse ? Win.closeHover : "transparent"
                  z: 2
                  FluentIcon { anchors.centerIn: parent; name: "dismiss"; size: Win.px(10); color: deskCloseMouse.containsMouse ? "white" : Win.text }
                  MouseArea { id: deskCloseMouse; anchors.fill: parent; hoverEnabled: true; onClicked: root.removeDesktop(desk.desktop) }
                }
              }

              ClippingRectangle {
                id: preview
                anchors.top: deskHead.bottom
                anchors.topMargin: Win.px(4)
                width: parent.width
                height: strip.previewH
                radius: Win.radiusOverlay
                color: Win.dark ? "#1b2b4a" : "#c8dcf0"
                Image {
                  anchors.fill: parent
                  source: wallpaper.path ? "file://" + wallpaper.path : ""
                  sourceSize: Qt.size(440, 280)
                  fillMode: Image.PreserveAspectCrop
                  asynchronous: true
                  visible: status === Image.Ready
                }
                // The desktop's windows in miniature, where they are on it.
                Repeater {
                  model: ScriptModel { values: root.opened ? root.visibleOn(desk.desktop) : [] }
                  delegate: Item {
                    id: mini
                    required property var modelData
                    readonly property var ipc: (modelData && modelData.lastIpcObject) || ({})
                    readonly property bool placed: !!ipc.at && !!ipc.size
                    readonly property real zoom: preview.width / strip.screenW
                    visible: placed
                    x: placed ? (ipc.at[0] - strip.screenX) * zoom : 0
                    y: placed ? (ipc.at[1] - strip.screenY) * zoom : 0
                    width: placed ? Math.max(2, ipc.size[0] * zoom) : 2
                    height: placed ? Math.max(2, ipc.size[1] * zoom) : 2
                    // Fullscreen over floating over tiled, then as Hyprland stacks them.
                    z: (ipc.fullscreen ? 20000 : ipc.floating ? 10000 : 0) + (root.stacking[Wm.addr(modelData ? modelData.address : "")] || 0)

                    Rectangle {
                      anchors.fill: parent
                      radius: 2
                      color: Win.solid
                      Image {
                        visible: !miniCopy.hasContent
                        anchors.centerIn: parent
                        width: Math.min(Win.px(20), parent.width * 0.6, parent.height * 0.6); height: width
                        sourceSize: Qt.size(48, 48)
                        source: mini.modelData && mini.modelData.wayland ? root.iconFor(mini.modelData.wayland.appId) : ""
                      }
                    }
                    // A still, taken again every second: live copies of every
                    // window on every desktop would be a lot of GPU work.
                    ScreencopyView {
                      id: miniCopy
                      // Drawn three times as large and then scaled down through
                      // mipmaps: straight to this size, text turns to specks.
                      width: mini.width * 3
                      height: mini.height * 3
                      scale: 1 / 3
                      transformOrigin: Item.TopLeft
                      captureSource: root.opened && mini.modelData ? mini.modelData.wayland : null
                      live: false
                      paintCursor: false
                      layer.enabled: true
                      layer.smooth: true
                      layer.mipmap: true
                    }
                    Rectangle {
                      anchors.fill: parent
                      radius: 2
                      color: "transparent"
                      border.width: 1
                      border.color: Win.strokeSurface
                    }
                    Timer {
                      interval: 1000
                      repeat: true
                      running: root.opened
                      onTriggered: miniCopy.captureFrame()
                    }
                  }
                }
              }
              Rectangle {
                anchors.fill: preview
                radius: preview.radius
                color: "transparent"
                border.width: desk.current ? 2 : (deskMouse.containsMouse ? 1 : 0)
                border.color: desk.current ? Win.accent : Win.strokeSurface
              }

              MouseArea {
                id: deskMouse
                anchors.fill: parent
                hoverEnabled: true
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                onEntered: root.hoverDesktop = desk.desktop
                onDoubleClicked: root.renaming = desk.desktop
                onClicked: function(m) {
                  if (m.button === Qt.RightButton) {
                    var d = desk.desktop
                    menu.popup(desk, m.x, m.y, [
                      { text: tr.t("rename"), icon: "rename", action: function() { root.renaming = d } },
                      { text: tr.t("remove"), icon: "dismiss", danger: false, action: function() { root.removeDesktop(d) } }
                    ])
                  } else root.switchTo(desk.desktop)
                }
              }
            }
          }

          // New desktop
          Item {
            width: Win.px(140)
            height: Win.px(126)
            visible: root.desktopCount < 10
            Rectangle {
              anchors.bottom: parent.bottom
              width: parent.width
              height: parent.height - Win.px(30)
              radius: Win.radiusOverlay
              color: newMouse.containsMouse ? Win.subtleHover : "transparent"
              border.width: 1
              border.color: Win.strokeSurface
              Column {
                anchors.centerIn: parent
                spacing: Win.px(6)
                FluentIcon { anchors.horizontalCenter: parent.horizontalCenter; name: "add"; size: Win.px(20) }
                Label { anchors.horizontalCenter: parent.horizontalCenter; text: tr.t("newDesktop"); font.pixelSize: Win.caption }
              }
              MouseArea { id: newMouse; anchors.fill: parent; hoverEnabled: true; onClicked: root.newDesktop() }
              DropArea {
                anchors.fill: parent
                keys: ["winarchy-window"]
                onDropped: function(d) { if (d.source && d.source.address) root.moveWindow(d.source.address, root.desktopCount + 1) }
              }
            }
          }
        }
      }
    }

    ContextMenu { id: menu; menuWidth: Win.px(240) }
  }

  // The current wallpaper, for the desktop previews.
  QtObject {
    id: wallpaper
    property string path: ""
  }
  Bounded {
    id: wallProc
    running: root.opened
    argv: ["sh", "-c", "readlink -f \"$HOME/.local/state/omarchy/current/background\""]
    seconds: 3
    onOutput: function(text) { if (text.trim()) wallpaper.path = text.trim() }
  }
}
