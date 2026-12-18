import QtQuick
import "../winarchy-common"

// A Quick Settings toggle: a rounded button that fills with the accent colour
// when on, its name beneath. With `more` it splits, and the right part opens
// the tile's page (the networks for Wi-Fi, the devices for Bluetooth).
Item {
  id: tile
  property string icon: ""
  property string label: ""
  property bool checked: false
  property bool more: false
  property bool available: true
  signal toggled()
  signal moreClicked()

  implicitWidth: Win.px(96)
  implicitHeight: Win.px(48) + Win.px(30)

  readonly property color fill: !available ? "transparent" : checked ? Win.accent : Win.control
  readonly property color fillHover: checked ? Win.accentHover : Win.controlHover
  readonly property color glyph: !available ? Win.textDisabled : checked ? Win.onAccent : Win.text

  Rectangle {
    id: body
    width: parent.width
    height: Win.px(48)
    radius: Win.radiusControl
    color: tile.fill
    border.width: tile.checked ? 0 : 1
    border.color: Win.stroke
    clip: true

    Rectangle {
      anchors.fill: parent
      anchors.rightMargin: tile.more ? parent.width / 3 : 0
      color: main.pressed ? Qt.rgba(0, 0, 0, 0.08) : main.containsMouse ? (tile.checked ? Qt.rgba(1, 1, 1, 0.08) : Win.subtleHover) : "transparent"
      FluentIcon {
        anchors.centerIn: parent
        name: tile.icon
        filled: tile.checked
        size: Win.px(18)
        color: tile.glyph
      }
      MouseArea { id: main; anchors.fill: parent; hoverEnabled: true; enabled: tile.available; onClicked: tile.toggled() }
    }
    Rectangle {
      visible: tile.more
      x: parent.width * 2 / 3
      width: 1
      height: parent.height
      color: tile.checked ? Qt.rgba(0, 0, 0, 0.15) : Win.stroke
    }
    Rectangle {
      visible: tile.more
      anchors.right: parent.right
      width: parent.width / 3
      height: parent.height
      color: side.pressed ? Qt.rgba(0, 0, 0, 0.08) : side.containsMouse ? (tile.checked ? Qt.rgba(1, 1, 1, 0.08) : Win.subtleHover) : "transparent"
      FluentIcon { anchors.centerIn: parent; name: "chevron_right"; size: Win.px(12); color: tile.glyph }
      MouseArea { id: side; anchors.fill: parent; hoverEnabled: true; onClicked: tile.moreClicked() }
    }
  }
  Label {
    anchors.top: body.bottom
    anchors.topMargin: Win.px(6)
    width: parent.width
    horizontalAlignment: Text.AlignHCenter
    text: tile.label
    font.pixelSize: Win.caption
    color: tile.available ? Win.text : Win.textDisabled
    elide: Text.ElideRight
  }
}
