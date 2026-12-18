import QtQuick
import "../winarchy-common"

// "More Wi-Fi settings" at the foot of a Quick Settings page.
Item {
  id: link
  property string text: ""
  signal clicked()
  width: parent ? parent.width : 0
  height: Win.px(44)
  Divider { anchors.top: parent.top; anchors.left: parent.left; anchors.right: parent.right }
  SubtleButton {
    x: Win.px(8)
    anchors.verticalCenter: parent.verticalCenter
    height: Win.px(32)
    width: label.implicitWidth + Win.px(24)
    onClicked: link.clicked()
    Label { id: label; anchors.centerIn: parent; text: link.text; font.pixelSize: Win.caption + 1 }
  }
}
