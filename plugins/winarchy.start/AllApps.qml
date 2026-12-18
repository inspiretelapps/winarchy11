import QtQuick
import Quickshell
import "../winarchy-common"

// All apps: every installed app, A to Z under letter headings.
Item {
  id: all
  property var start: null
  readonly property real pad: Win.px(32)

  // Rebuilt when the page shows, so newly installed apps appear.
  property var rows: []
  onVisibleChanged: if (visible) rebuild()
  function rebuild() {
    var list = start.entries("").slice()
    list.sort(function(a, b) { return String(start.nameFor(a)).localeCompare(String(start.nameFor(b))) })
    var out = []
    var letter = ""
    for (var i = 0; i < list.length; i++) {
      var name = String(start.nameFor(list[i]))
      var first = name.charAt(0).toUpperCase()
      if (!/[A-Z]/.test(first)) first = "#"
      if (first !== letter) { letter = first; out.push({ header: true, letter: first }) }
      out.push({ header: false, entry: list[i], name: name })
    }
    rows = out
    view.positionViewAtBeginning()
  }

  Label {
    id: title
    x: all.pad + Win.px(20)
    height: Win.px(28)
    text: all.start.strings.t("allApps")
    strong: true
  }
  PillButton {
    anchors.right: parent.right
    anchors.rightMargin: all.pad + Win.px(20)
    anchors.verticalCenter: title.verticalCenter
    text: all.start.strings.t("back")
    back: true
    onClicked: all.start.page = "start"
  }

  ListView {
    id: view
    anchors.top: title.bottom
    anchors.topMargin: Win.px(12)
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.bottom: parent.bottom
    anchors.leftMargin: all.pad
    anchors.rightMargin: all.pad - Win.px(16)
    clip: true
    model: all.rows
    boundsBehavior: Flickable.StopAtBounds
    spacing: Win.px(2)
    delegate: Item {
      id: row
      required property var modelData
      width: view.width - Win.px(16)
      height: modelData.header ? Win.px(40) : Win.px(40)

      Label {
        visible: row.modelData.header
        x: Win.px(12)
        anchors.verticalCenter: parent.verticalCenter
        text: row.modelData.letter || ""
        strong: true
      }

      SubtleButton {
        id: btn
        visible: !row.modelData.header
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: function(m) {
          if (m.button === Qt.RightButton) {
            var id = row.modelData.entry.id
            menu.popup(btn, m.x, m.y, [
              { text: Prefs.isStartPinned(id) ? all.start.strings.t("unpinStart") : all.start.strings.t("pinStart"), icon: Prefs.isStartPinned(id) ? "pin_off" : "pin", action: function() { Prefs.toggleStartPin(id) } },
              { text: Prefs.isTaskbarPinned(id) ? all.start.strings.t("unpinTaskbar") : all.start.strings.t("pinTaskbar"), icon: Prefs.isTaskbarPinned(id) ? "pin_off" : "pin", action: function() { Prefs.toggleTaskbarPin(id) } }
            ])
          } else all.start.launch(row.modelData.entry)
        }
        Image {
          id: icon
          x: Win.px(12)
          anchors.verticalCenter: parent.verticalCenter
          width: Win.px(24); height: Win.px(24)
          sourceSize: Qt.size(48, 48)
          source: row.modelData.header ? "" : all.start.iconFor(row.modelData.entry)
          asynchronous: true
        }
        Label {
          anchors.left: icon.right
          anchors.leftMargin: Win.px(14)
          anchors.right: parent.right
          anchors.verticalCenter: parent.verticalCenter
          text: row.modelData.name || ""
        }
      }
    }
  }
  ContextMenu { id: menu; menuWidth: Win.px(220) }
}
