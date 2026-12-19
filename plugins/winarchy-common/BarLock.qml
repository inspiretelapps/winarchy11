import QtQuick

// Keeps a Winarchy widget on the bar. Omarchy's bar lets a widget be dragged
// about, and removes it when it is let go of away from the bar. The whole
// Winarchy taskbar is one widget, so a slip of the mouse on an icon would take
// Start and every app with it. The bar reads the press with an area over the
// widget, so this sits above that and answers left presses itself. A press that
// ends on the button it began on is a click, however the hand shook.
Item {
  id: lock

  property Item widget: null

  // The bar's slot for the widget, found again when the bar moves it.
  readonly property Item barSlot: {
    for (var p = widget ? widget.parent : null; p; p = p.parent)
      if ("widgetKey" in p && "dragSource" in p) return p
    return null
  }
  parent: barSlot || widget
  anchors.fill: parent
  z: 1000

  // The button at a point of the lock: the innermost item with a mouse area
  // and a clicked signal of its own (SubtleButton, or anything shaped like it).
  function buttonAt(x, y) {
    var found = null
    var item = lock.widget
    while (item) {
      if ("mouseArea" in item && typeof item.clicked === "function") found = item
      var local = lock.mapToItem(item, x, y)
      item = item.childAt(local.x, local.y)
    }
    return found
  }

  // Left presses only: the others, the wheel and hovering go to the buttons.
  MouseArea {
    anchors.fill: parent
    acceptedButtons: Qt.LeftButton
    preventStealing: true
    property var from: null
    onPressed: function(m) { from = lock.buttonAt(m.x, m.y) }
    onCanceled: from = null
    onReleased: function(m) {
      var button = from
      from = null
      if (button && lock.buttonAt(m.x, m.y) === button)
        button.clicked({ button: Qt.LeftButton, x: button.width / 2, y: button.height / 2, modifiers: m.modifiers, accepted: true })
    }
  }
}
