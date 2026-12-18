import QtQuick

// Fluent standard and accent buttons.
Rectangle {
  id: button

  property string text: ""
  property string icon: ""
  property bool accent: false
  property bool enabledState: true
  property alias hovered: mouse.containsMouse

  signal clicked()

  implicitHeight: Win.px(32)
  implicitWidth: Math.max(Win.px(96), row.implicitWidth + Win.px(24))
  radius: Win.radiusControl
  opacity: enabledState ? 1 : 0.5
  color: accent
    ? (mouse.pressed ? Win.accentPressed : (mouse.containsMouse ? Win.accentHover : Win.accent))
    : (mouse.pressed ? Win.controlPressed : (mouse.containsMouse ? Win.controlHover : Win.control))
  border.width: 1
  border.color: accent ? Qt.rgba(1, 1, 1, 0.08) : Win.stroke
  Behavior on color { ColorAnimation { duration: Win.duration(83) } }

  Row {
    id: row
    anchors.centerIn: parent
    spacing: Win.px(8)
    FluentIcon {
      visible: button.icon !== ""
      name: button.icon
      size: Win.px(16)
      color: button.accent ? Win.onAccent : Win.text
      anchors.verticalCenter: parent.verticalCenter
    }
    Label {
      text: button.text
      visible: text !== ""
      color: button.accent ? Win.onAccent : Win.text
      anchors.verticalCenter: parent.verticalCenter
    }
  }

  MouseArea {
    id: mouse
    anchors.fill: parent
    hoverEnabled: true
    enabled: button.enabledState
    onClicked: button.clicked()
  }
}
