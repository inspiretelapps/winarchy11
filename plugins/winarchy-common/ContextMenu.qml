import QtQuick
import Quickshell

// A Windows 11 context menu as a popup: acrylic, rounded, small icons, a
// click anywhere else closes it. `model` is a list of
// { text, icon, shortcut, danger, separator, action: function } rows.
PopupWindow {
  id: menu
  property var model: []
  property real menuWidth: Win.px(240)
  property Item anchorItem: null
  // Where to open, relative to anchorItem; by default above it.
  property real openX: 0
  property real openY: 0
  property bool above: true
  // For a menu of the taskbar's: above it, or below it when it is at the top.
  property bool onTaskbar: false
  readonly property bool opensUp: onTaskbar ? !Win.barTop : above

  function popup(item, x, y, rows) {
    menu.anchorItem = item
    menu.model = rows
    menu.openX = x
    menu.openY = menu.onTaskbar && Win.barTop ? item.height - y : y
    menu.visible = true
  }
  function dismiss() { menu.visible = false }

  color: "transparent"
  grabFocus: true
  implicitWidth: menuWidth + 2 * pad
  implicitHeight: column.implicitHeight + Win.px(8) + 2 * pad
  readonly property real pad: Win.px(20)

  anchor.item: anchorItem
  anchor.rect.x: openX - pad
  anchor.rect.y: opensUp ? openY - implicitHeight + pad : openY - pad
  anchor.rect.width: 1
  anchor.rect.height: 1

  Surface {
    id: card
    x: menu.pad
    y: menu.pad
    width: menu.menuWidth
    height: column.implicitHeight + Win.px(8)
    color: Win.acrylic
    elevation: 16
    opacity: menu.visible ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: Win.duration(100) } }

    Column {
      id: column
      x: Win.px(4)
      y: Win.px(4)
      width: parent.width - Win.px(8)
      Repeater {
        model: menu.model
        delegate: MenuItem {
          required property var modelData
          text: modelData.text || ""
          icon: modelData.icon || ""
          shortcut: modelData.shortcut || ""
          danger: !!modelData.danger
          separator: !!modelData.separator
          onClicked: {
            menu.dismiss()
            if (typeof modelData.action === "function") modelData.action()
          }
        }
      }
    }
  }
}
