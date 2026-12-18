import QtQuick

// Windows 11 toggle switch: 40x20 pill, knob grows on hover.
Item {
  id: toggle
  property bool checked: false
  signal toggled(bool checked)

  implicitWidth: Win.px(40)
  implicitHeight: Win.px(20)

  Rectangle {
    anchors.fill: parent
    radius: height / 2
    color: toggle.checked ? (mouse.containsMouse ? Win.accentHover : Win.accent) : (mouse.containsMouse ? Win.controlHover : "transparent")
    border.width: toggle.checked ? 0 : 1
    border.color: Win.controlStrong
    Behavior on color { ColorAnimation { duration: Win.duration(120) } }

    Rectangle {
      readonly property real d: mouse.pressed ? parent.height - 6 : (mouse.containsMouse ? parent.height - 8 : parent.height - 10)
      width: mouse.pressed ? d + 3 : d
      height: d
      radius: d / 2
      anchors.verticalCenter: parent.verticalCenter
      x: toggle.checked ? parent.width - width - (parent.height - d) / 2 : (parent.height - d) / 2
      color: toggle.checked ? Win.onAccent : Win.controlStrong
      Behavior on x { NumberAnimation { duration: Win.duration(167); easing.type: Easing.Bezier; easing.bezierCurve: Win.decelerate } }
      Behavior on width { NumberAnimation { duration: Win.duration(83) } }
      Behavior on height { NumberAnimation { duration: Win.duration(83) } }
    }
  }

  MouseArea {
    id: mouse
    anchors.fill: parent
    hoverEnabled: true
    onClicked: toggle.toggled(!toggle.checked)
  }
}
