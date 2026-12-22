import QtQuick
import "plugins/winarchy-common"

// The part of Winarchy with no button: the desktop icons, in Windows mode only.
Item {
  id: root

  property var shell: null
  property var manifest: null

  Loader {
    active: Mode.windows
    source: "plugins/winarchy.desktop/Desktop.qml"
    onLoaded: item.shell = Qt.binding(function() { return root.shell })
  }
}
