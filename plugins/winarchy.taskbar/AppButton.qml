import QtQuick
import Quickshell
import Quickshell.Wayland
import "../winarchy-common"

// One app on the taskbar: icon, running indicator, hover previews and the
// jump list.
SubtleButton {
  id: button

  property var item: null
  property var taskbar: null

  readonly property bool running: item && item.windows.length > 0
  readonly property bool active: item ? taskbar.isActive(item) : false

  width: taskbar.slot
  height: taskbar.slotHeight
  acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
  checked: active
  tooltip: taskbar.nameFor(item)

  onClicked: function(m) {
    previewTimer.stop()
    previews.visible = false
    if (m.button === Qt.RightButton) openJumpList()
    else if (m.button === Qt.MiddleButton) taskbar.launchEntry(item.key)
    else taskbar.click(item, button)
  }

  Image {
    id: icon
    anchors.centerIn: parent
    anchors.verticalCenterOffset: -Win.px(1)
    width: taskbar.iconSize
    height: taskbar.iconSize
    sourceSize: Qt.size(taskbar.iconSize * 2, taskbar.iconSize * 2)
    source: taskbar.iconFor(item)
    asynchronous: true
    smooth: true
    mipmap: true
    scale: button.pressed ? 0.86 : 1
    Behavior on scale { NumberAnimation { duration: Win.duration(100); easing.type: Easing.OutCubic } }
  }

  // Running indicator: a short grey dash, a longer accent bar when active.
  Rectangle {
    visible: button.running
    anchors.horizontalCenter: parent.horizontalCenter
    anchors.bottom: parent.bottom
    anchors.bottomMargin: taskbar.compact ? 0 : Win.px(2)
    height: Win.px(3)
    radius: height / 2
    width: button.active ? Win.px(16) : Win.px(6)
    color: button.active ? Win.accent : Win.textTertiary
    Behavior on width { NumberAnimation { duration: Win.duration(167); easing.type: Easing.Bezier; easing.bezierCurve: Win.decelerate } }
  }

  // ---------------------------------------------------------- previews
  Timer {
    id: previewTimer
    interval: 450
    onTriggered: button.showPreviews(false)
  }
  Timer {
    id: hideTimer
    interval: 250
    onTriggered: if (!button.hovered && !previewHover.hovered) previews.visible = false
  }
  onHoveredChanged: {
    if (hovered && running) { hideTimer.stop(); previewTimer.restart() }
    else { previewTimer.stop(); hideTimer.restart() }
    var bar = taskbar.bar
    if (!bar) return
    if (hovered && !running) bar.showTooltip(button, taskbar.nameFor(item))
    else bar.hideTooltip(button)
  }

  property bool pinnedOpen: false
  function showPreviews(sticky) {
    if (!running) return
    pinnedOpen = sticky
    previews.visible = true
  }

  PopupWindow {
    id: previews
    color: "transparent"
    grabFocus: button.pinnedOpen
    readonly property real thumbW: Win.px(208)
    readonly property real thumbH: Win.px(128)
    readonly property real pad: Win.px(16)
    implicitWidth: Math.min(Win.px(1200), list.implicitWidth + Win.px(16)) + 2 * pad
    implicitHeight: thumbH + Win.px(48) + 2 * pad
    anchor.item: button
    anchor.rect.x: button.width / 2 - implicitWidth / 2
    anchor.rect.y: Win.barTop ? button.height - pad + Win.px(4) : -implicitHeight + pad - Win.px(4)
    anchor.rect.width: 1
    anchor.rect.height: 1

    HoverHandler { id: previewHover; onHoveredChanged: if (!hovered) hideTimer.restart() }

    Surface {
      x: previews.pad
      y: previews.pad
      width: parent.width - 2 * previews.pad
      height: parent.height - 2 * previews.pad
      elevation: 20

      Row {
        id: list
        anchors.centerIn: parent
        spacing: Win.px(4)
        Repeater {
          model: button.item ? button.item.windows : []
          delegate: SubtleButton {
            id: tile
            required property var modelData
            width: previews.thumbW
            height: previews.thumbH + Win.px(40)
            checked: modelData.toplevel.activated
            onClicked: {
              previews.visible = false
              Wm.activate(modelData.address, modelData.minimized)
            }
            Row {
              id: titleRow
              x: Win.px(8); y: Win.px(8)
              width: parent.width - Win.px(16)
              spacing: Win.px(8)
              Image {
                width: Win.px(16); height: Win.px(16)
                sourceSize: Qt.size(32, 32)
                source: button.taskbar.iconFor(button.item)
                anchors.verticalCenter: parent.verticalCenter
              }
              Label {
                width: parent.width - Win.px(16 + 8 + 24)
                text: tile.modelData.title || button.taskbar.nameFor(button.item)
                font.pixelSize: Win.caption
                anchors.verticalCenter: parent.verticalCenter
              }
            }
            SubtleButton {
              visible: tile.hovered || hovered
              width: Win.px(24); height: Win.px(24)
              anchors.right: parent.right; anchors.rightMargin: Win.px(6)
              y: Win.px(4)
              color: hovered ? Win.closeHover : "transparent"
              onClicked: Wm.close(tile.modelData.address)
              FluentIcon { anchors.centerIn: parent; name: "dismiss"; size: Win.px(12); color: parent.hovered ? "#FFFFFF" : Win.text }
            }
            Item {
              x: Win.px(8); y: Win.px(32)
              width: parent.width - Win.px(16)
              height: previews.thumbH
              ScreencopyView {
                id: thumb
                anchors.centerIn: parent
                readonly property real srcW: hasContent && sourceSize.width > 0 ? sourceSize.width : parent.width
                readonly property real srcH: hasContent && sourceSize.height > 0 ? sourceSize.height : parent.height
                readonly property real fit: Math.min(parent.width / srcW, parent.height / srcH)
                width: Math.max(1, srcW * fit)
                height: Math.max(1, srcH * fit)
                captureSource: previews.visible && !tile.modelData.minimized ? tile.modelData.toplevel : null
                live: previews.visible
                paintCursor: false
                constraintSize: Qt.size(Math.ceil(parent.width), Math.ceil(parent.height))
              }
              Image {
                anchors.centerIn: parent
                visible: !thumb.hasContent
                width: Win.px(40); height: Win.px(40)
                sourceSize: Qt.size(80, 80)
                source: button.taskbar.iconFor(button.item)
              }
            }
          }
        }
      }
    }
  }

  // ---------------------------------------------------------- jump list
  ContextMenu { id: jumpList; onTaskbar: true; menuWidth: Win.px(256) }

  function openJumpList() {
    var entry = DesktopEntries.byId(item.key)
    var rows = []
    if (entry) {
      var actions = entry.actions || []
      for (var i = 0; i < actions.length && i < 6; i++) {
        (function(action) {
          rows.push({ text: action.name, icon: "", action: function() { action.execute() } })
        })(actions[i])
      }
      if (actions.length > 0) rows.push({ separator: true })
      rows.push({ text: entry.name, icon: "open", action: function() { taskbar.launchEntry(item.key) } })
    }
    var pinned = Prefs.isTaskbarPinned(item.key)
    if (entry) rows.push({ text: pinned ? taskbar.strings.t("unpin") : taskbar.strings.t("pin"), icon: pinned ? "pin_off" : "pin",
      action: function() { Prefs.toggleTaskbarPin(item.key) } })
    if (running) {
      var windows = item.windows.slice()
      rows.push({ text: windows.length > 1 ? taskbar.strings.t("closeAll") : taskbar.strings.t("close"), icon: "dismiss",
        action: function() { for (var j = 0; j < windows.length; j++) Wm.close(windows[j].address) } })
    }
    jumpList.popup(button, button.width / 2 - Win.px(128), 0, rows)
  }
}
