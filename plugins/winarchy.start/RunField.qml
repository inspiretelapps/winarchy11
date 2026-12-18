import QtQuick
import "../winarchy-common"

Rectangle {
  id: box
  property alias text: input.text
  property alias input: input
  signal accepted()
  signal escaped()
  implicitHeight: Win.px(32)
  radius: Win.radiusControl
  color: input.activeFocus ? Win.inputActive : Win.control
  border.width: 1
  border.color: Win.stroke
  clip: true
  TextInput {
    id: input
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.leftMargin: Win.px(10)
    anchors.rightMargin: Win.px(10)
    anchors.verticalCenter: parent.verticalCenter
    color: Win.text
    selectionColor: Win.accent
    selectedTextColor: Win.onAccent
    font.family: Win.fontFamily
    font.pixelSize: Win.body
    onAccepted: box.accepted()
    Keys.onEscapePressed: box.escaped()
  }
  Rectangle {
    anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom
    anchors.leftMargin: 1; anchors.rightMargin: 1
    height: input.activeFocus ? 2 : 1
    color: input.activeFocus ? Win.accent : Win.strokeControlBottom
  }
}
