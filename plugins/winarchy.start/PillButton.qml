import QtQuick
import "../winarchy-common"

// The small "All apps >" / "< Back" buttons in Start's headers.
Rectangle {
  id: pill
  property string text: ""
  property bool back: false
  signal clicked()
  implicitWidth: row.implicitWidth + Win.px(16)
  implicitHeight: Win.px(24)
  width: implicitWidth
  height: implicitHeight
  radius: Win.radiusControl
  color: mouse.pressed ? Win.controlPressed : (mouse.containsMouse ? Win.controlHover : Win.control)
  border.width: 1
  border.color: Win.stroke
  Row {
    id: row
    anchors.centerIn: parent
    spacing: Win.px(6)
    FluentIcon { visible: pill.back; name: "chevron_left"; size: Win.px(10); anchors.verticalCenter: parent.verticalCenter }
    Label { text: pill.text; font.pixelSize: Win.caption; anchors.verticalCenter: parent.verticalCenter }
    FluentIcon { visible: !pill.back; name: "chevron_right"; size: Win.px(10); anchors.verticalCenter: parent.verticalCenter }
  }
  MouseArea { id: mouse; anchors.fill: parent; hoverEnabled: true; onClicked: pill.clicked() }
}
