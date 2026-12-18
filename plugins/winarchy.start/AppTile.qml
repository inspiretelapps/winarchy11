import QtQuick
import Quickshell
import "../winarchy-common"

// A pinned app in Start: 32px icon over its name. Right click for pin
// options; drag onto another tile to move it there.
SubtleButton {
  id: tile
  property var entry: null
  property var start: null
  property int tileIndex: 0

  acceptedButtons: Qt.LeftButton | Qt.RightButton
  onClicked: function(m) {
    if (m.button === Qt.RightButton) openMenu(m.x, m.y)
    else if (!dragging) start.launch(entry)
  }

  property bool dragging: drag.active
  Drag.active: drag.active
  Drag.source: tile
  Drag.keys: ["winarchy-start-pin"]
  Drag.hotSpot.x: width / 2
  Drag.hotSpot.y: height / 2
  DragHandler {
    id: drag
    target: null
    onActiveChanged: if (!active && dropTarget.containsDrag === false) tile.opacity = 1
  }

  DropArea {
    id: dropTarget
    anchors.fill: parent
    keys: ["winarchy-start-pin"]
    onDropped: function(d) {
      if (d.source && d.source !== tile && d.source.entry)
        Prefs.moveStartPin(d.source.entry.id, tile.tileIndex)
    }
  }
  Rectangle {
    anchors.fill: parent
    radius: Win.radiusControl
    color: "transparent"
    border.width: dropTarget.containsDrag ? 2 : 0
    border.color: Win.accent
  }
  opacity: drag.active ? 0.5 : 1

  Image {
    id: icon
    anchors.horizontalCenter: parent.horizontalCenter
    y: Win.px(14)
    width: Win.px(32)
    height: Win.px(32)
    sourceSize: Qt.size(64, 64)
    source: tile.start.iconFor(tile.entry)
    asynchronous: true
    smooth: true
    mipmap: true
    scale: tile.pressed ? 0.9 : 1
    Behavior on scale { NumberAnimation { duration: Win.duration(100) } }
  }
  Label {
    anchors.top: icon.bottom
    anchors.topMargin: Win.px(8)
    anchors.horizontalCenter: parent.horizontalCenter
    width: parent.width - Win.px(8)
    horizontalAlignment: Text.AlignHCenter
    text: tile.start.nameFor(tile.entry)
    font.pixelSize: Win.caption
  }

  ContextMenu { id: menu; menuWidth: Win.px(220) }
  function openMenu(x, y) {
    var id = entry.id
    var onTaskbar = Prefs.isTaskbarPinned(id)
    menu.popup(tile, x, y, [
      { text: start.strings.t("unpinStart"), icon: "pin_off", action: function() { Prefs.toggleStartPin(id) } },
      { text: onTaskbar ? start.strings.t("unpinTaskbar") : start.strings.t("pinTaskbar"), icon: onTaskbar ? "pin_off" : "pin", action: function() { Prefs.toggleTaskbarPin(id) } },
      { text: start.strings.t("moveFront"), icon: "arrow_up", action: function() { Prefs.moveStartPin(id, 0) } }
    ])
  }
}
