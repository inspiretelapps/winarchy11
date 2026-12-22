import QtQuick
import qs.Ui

// Winarchy on the bar. Omarchy gives a plugin one bar widget, which can sit on
// the bar more than once; the entry's "part" in shell.json says which piece it
// is there:
//
//   { "id": "io.github.inspiretelapps.winarchy", "part": "taskbar" }
//
//   taskbar    Start, Search, Task View and the apps
//   overflow   the hidden-icons chevron
//   tray       network, volume, battery, clock, Show desktop
//   (none)     the button that switches desktops, which is what enabling the
//              plugin puts on the Omarchy bar
//
// `winarchy mode windows` lays out the first three.
BarWidget {
  id: root
  moduleName: "io.github.inspiretelapps.winarchy"

  readonly property var parts: ({
    "taskbar": "plugins/winarchy.taskbar/Taskbar.qml",
    "overflow": "plugins/winarchy.overflow/Overflow.qml",
    "tray": "plugins/winarchy.tray/Tray.qml",
    "": "plugins/winarchy.switch/SwitchButton.qml"
  })
  readonly property string part: String(setting("part", ""))

  // The bar hands over the settings once the widget exists. Until then the
  // part is not known, and the wrong one would show for a moment.
  property bool settled: false
  onSettingsChanged: settled = true

  implicitWidth: loader.item ? loader.item.implicitWidth : 0
  implicitHeight: loader.item ? loader.item.implicitHeight : barSize

  Loader {
    id: loader
    anchors.fill: parent
    active: root.settled && root.bar !== null
    source: Qt.resolvedUrl(root.parts[root.part] || root.parts[""])
    onLoaded: {
      item.bar = Qt.binding(function() { return root.bar })
      item.settings = Qt.binding(function() { return root.settings })
      item.fixedEdge = Qt.binding(function() { return root.fixedEdge })
    }
  }
}
