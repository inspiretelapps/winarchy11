import QtQuick

// Windows 11 slider: 4px track, accent fill, a round thumb with an accent
// dot that grows on hover. `value` is 0..1; `moved` fires while dragging.
Item {
  id: slider
  property real value: 0
  property bool dragging: mouse.pressed
  signal moved(real value)
  signal released(real value)

  implicitWidth: Win.px(200)
  implicitHeight: Win.px(32)

  readonly property real thumb: Win.px(20)
  readonly property real usable: width - thumb
  readonly property real shown: dragging ? mouse.dragValue : Math.max(0, Math.min(1, value))

  Rectangle {
    x: slider.thumb / 2
    width: slider.usable
    height: Win.px(4)
    radius: height / 2
    anchors.verticalCenter: parent.verticalCenter
    color: Win.controlStrong
    opacity: 0.9
  }
  Rectangle {
    x: slider.thumb / 2
    width: slider.usable * slider.shown
    height: Win.px(4)
    radius: height / 2
    anchors.verticalCenter: parent.verticalCenter
    color: Win.accent
  }
  Rectangle {
    id: knob
    width: slider.thumb
    height: slider.thumb
    radius: width / 2
    x: slider.usable * slider.shown
    anchors.verticalCenter: parent.verticalCenter
    color: Win.dark ? "#454545" : "#FFFFFF"
    border.width: 1
    border.color: Win.stroke
    Rectangle {
      anchors.centerIn: parent
      readonly property real d: mouse.pressed ? parent.width * 0.42 : (mouse.containsMouse ? parent.width * 0.58 : parent.width * 0.5)
      width: d
      height: d
      radius: d / 2
      color: Win.accent
      Behavior on width { NumberAnimation { duration: Win.duration(83) } }
      Behavior on height { NumberAnimation { duration: Win.duration(83) } }
    }
  }

  MouseArea {
    id: mouse
    anchors.fill: parent
    hoverEnabled: true
    preventStealing: true
    property real dragValue: 0
    function valueAt(x) { return Math.max(0, Math.min(1, (x - slider.thumb / 2) / Math.max(1, slider.usable))) }
    onPressed: function(m) { dragValue = valueAt(m.x); slider.moved(dragValue) }
    onPositionChanged: function(m) { if (pressed) { dragValue = valueAt(m.x); slider.moved(dragValue) } }
    onReleased: slider.released(dragValue)
    onWheel: function(w) {
      var step = (w.angleDelta.y || -w.angleDelta.x) > 0 ? 0.02 : -0.02
      var next = Math.max(0, Math.min(1, slider.value + step))
      slider.moved(next)
      slider.released(next)
    }
  }
}
