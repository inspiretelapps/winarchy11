import QtQuick
import "../winarchy-common"

// "< Wi-Fi          [switch]" at the top of a Quick Settings page.
Item {
  id: header
  property string title: ""
  property bool showSwitch: false
  property bool checked: false
  signal back()
  signal toggled(bool on)
  height: Win.px(48)

  SubtleButton {
    id: backButton
    x: Win.px(12)
    anchors.verticalCenter: parent.verticalCenter
    width: Win.px(36); height: Win.px(36)
    onClicked: header.back()
    FluentIcon { anchors.centerIn: parent; name: "chevron_left"; size: Win.px(14) }
  }
  Label {
    anchors.left: backButton.right
    anchors.leftMargin: Win.px(8)
    anchors.verticalCenter: parent.verticalCenter
    text: header.title
    font.pixelSize: Win.body + 1
    strong: true
  }
  ToggleSwitch {
    visible: header.showSwitch
    anchors.right: parent.right
    anchors.rightMargin: Win.px(20)
    anchors.verticalCenter: parent.verticalCenter
    checked: header.checked
    onToggled: function(on) { header.toggled(on) }
  }
}
