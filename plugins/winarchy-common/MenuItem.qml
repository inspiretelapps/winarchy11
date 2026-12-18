import QtQuick

// One row of a ContextMenu.
SubtleButton {
  id: item
  property string text: ""
  property string icon: ""
  property string shortcut: ""
  property bool danger: false
  property bool separator: false

  width: parent ? parent.width : Win.px(200)
  implicitHeight: separator ? Win.px(9) : Win.px(32)
  hoverEnabled: !separator
  enabled: !separator
  color: separator ? "transparent" : (pressed ? Win.subtlePressed : (hovered ? Win.subtleHover : "transparent"))

  Divider {
    visible: item.separator
    anchors.verticalCenter: parent.verticalCenter
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.leftMargin: -Win.px(4)
    anchors.rightMargin: -Win.px(4)
  }

  FluentIcon {
    id: glyph
    visible: !item.separator && item.icon !== ""
    name: item.icon
    size: Win.px(16)
    color: item.danger ? Win.danger : Win.text
    anchors.left: parent.left
    anchors.leftMargin: Win.px(12)
    anchors.verticalCenter: parent.verticalCenter
  }
  Label {
    visible: !item.separator
    text: item.text
    color: item.danger ? Win.danger : Win.text
    anchors.left: parent.left
    anchors.leftMargin: item.icon !== "" ? Win.px(40) : Win.px(12)
    anchors.right: hint.left
    anchors.rightMargin: Win.px(12)
    anchors.verticalCenter: parent.verticalCenter
  }
  Label {
    id: hint
    visible: !item.separator && item.shortcut !== ""
    text: item.shortcut
    secondary: true
    font.pixelSize: Win.caption
    anchors.right: parent.right
    anchors.rightMargin: Win.px(12)
    anchors.verticalCenter: parent.verticalCenter
  }
}
