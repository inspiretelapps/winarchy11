import QtQuick

// A transparent control that shows a fill on hover and press: taskbar
// buttons, list rows, icon buttons. Put content inside; `checked` keeps the
// selected fill.
Rectangle {
  id: button

  property bool checked: false
  property bool hoverEnabled: true
  property alias hovered: mouse.containsMouse
  property alias pressed: mouse.pressed
  property alias mouseArea: mouse
  property int acceptedButtons: Qt.LeftButton
  property string tooltip: ""

  signal clicked(var mouse)
  signal pressAndHold(var mouse)

  radius: Win.radiusControl
  color: mouse.pressed ? Win.subtlePressed
    : (mouse.containsMouse ? Win.subtleHover : (checked ? Win.subtleSelected : "transparent"))
  Behavior on color { ColorAnimation { duration: Win.duration(83) } }

  MouseArea {
    id: mouse
    anchors.fill: parent
    hoverEnabled: button.hoverEnabled
    acceptedButtons: button.acceptedButtons
    onClicked: function(m) { button.clicked(m) }
    onPressAndHold: function(m) { button.pressAndHold(m) }
  }
}
