import QtQuick
import Quickshell
import Quickshell.Services.SystemTray
import "../winarchy-common"

// The hidden-icons chevron and the grid of tray icons it opens.
SubtleButton {
  id: chevron
  property QtObject bar: null

  readonly property bool hasIcons: SystemTray.items.values.length > 0
  visible: hasIcons
  width: Win.px(28)
  height: bar ? Math.min(Win.px(40), bar.barSize - 2) : Win.px(40)
  checked: hiddenIcons.visible
  onClicked: hiddenIcons.visible = !hiddenIcons.visible

  FluentIcon {
    anchors.centerIn: parent
    name: "chevron_up"
    size: Win.px(14)
    rotation: hiddenIcons.visible !== Win.barTop ? 180 : 0
    Behavior on rotation { NumberAnimation { duration: Win.duration(150) } }
  }

  PopupWindow {
    id: hiddenIcons
    color: "transparent"
    grabFocus: true
    readonly property real pad: Win.px(16)
    readonly property int columns: Math.min(5, Math.max(1, SystemTray.items.values.length))
    implicitWidth: columns * Win.px(40) + Win.px(16) + 2 * pad
    implicitHeight: Math.ceil(SystemTray.items.values.length / columns) * Win.px(40) + Win.px(16) + 2 * pad
    anchor.item: chevron
    anchor.rect.x: chevron.width / 2 - implicitWidth / 2
    anchor.rect.y: Win.barTop ? chevron.height - pad + Win.px(8) : -implicitHeight + pad - Win.px(8)
    anchor.rect.width: 1
    anchor.rect.height: 1

    Surface {
      x: hiddenIcons.pad
      y: hiddenIcons.pad
      width: parent.width - 2 * hiddenIcons.pad
      height: parent.height - 2 * hiddenIcons.pad
      elevation: 16
      Grid {
        anchors.centerIn: parent
        columns: hiddenIcons.columns
        Repeater {
          model: SystemTray.items
          delegate: SubtleButton {
            id: trayButton
            required property var modelData
            width: Win.px(40)
            height: Win.px(40)
            acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
            onClicked: function(m) {
              if (m.button === Qt.RightButton || modelData.onlyMenu) {
                if (modelData.hasMenu) {
                  var p = trayButton.mapToItem(null, m.x, m.y)
                  modelData.display(hiddenIcons, p.x, p.y)
                }
              } else if (m.button === Qt.MiddleButton) {
                modelData.secondaryActivate()
              } else {
                hiddenIcons.visible = false
                modelData.activate()
              }
            }
            onHoveredChanged: {
              if (!chevron.bar) return
              var tip = modelData.tooltipTitle || modelData.title || modelData.id
              if (hovered && tip) chevron.bar.showTooltip(trayButton, tip)
              else chevron.bar.hideTooltip(trayButton)
            }
            Image {
              anchors.centerIn: parent
              width: Win.px(16)
              height: Win.px(16)
              sourceSize: Qt.size(32, 32)
              source: modelData.icon
              smooth: true
            }
          }
        }
      }
    }
  }
}
