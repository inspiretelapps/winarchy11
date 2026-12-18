import QtQuick
import "../winarchy-common"

// A Windows combo box: shows the current choice, opens a menu of the others.
// options: [{ text, value }].
Rectangle {
  id: choice
  property var options: []
  property var value: null
  signal chosen(var value)

  readonly property string currentText: {
    for (var i = 0; i < options.length; i++) if (String(options[i].value) === String(value)) return options[i].text
    return value === null || value === undefined ? "" : String(value)
  }
  implicitWidth: Math.max(Win.px(140), label.implicitWidth + Win.px(48))
  implicitHeight: Win.px(32)
  width: implicitWidth
  height: implicitHeight
  radius: Win.radiusControl
  color: mouse.pressed ? Win.controlPressed : mouse.containsMouse ? Win.controlHover : Win.control
  border.width: 1
  border.color: Win.stroke
  Label { id: label; x: Win.px(12); anchors.verticalCenter: parent.verticalCenter; text: choice.currentText }
  FluentIcon { anchors.right: parent.right; anchors.rightMargin: Win.px(10); anchors.verticalCenter: parent.verticalCenter; name: "chevron_down"; size: Win.px(12) }
  MouseArea {
    id: mouse
    anchors.fill: parent
    hoverEnabled: true
    onClicked: {
      var rows = choice.options.map(function(o) {
        return { text: o.text, icon: String(o.value) === String(choice.value) ? "checkmark" : "", action: function() { choice.chosen(o.value) } }
      })
      menu.popup(choice, 0, choice.height + Win.px(4), rows)
    }
  }
  ContextMenu { id: menu; menuWidth: Math.max(choice.width, Win.px(180)); above: false }
}
