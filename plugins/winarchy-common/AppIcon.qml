import QtQuick
import Quickshell

// An application's icon from its desktop entry icon name (or a path), with
// the generic executable icon as the fallback.
Image {
  id: icon
  property string iconName: ""
  property var candidates: []
  property real size: 24

  function resolve() {
    var list = []
    if (icon.iconName) list.push(icon.iconName)
    for (var i = 0; i < icon.candidates.length; i++) if (icon.candidates[i]) list.push(icon.candidates[i])
    var win11 = Win.appIcon(list)
    if (win11) return win11
    for (var j = 0; j < list.length; j++) {
      var n = String(list[j])
      if (n.indexOf("/") === 0) return "file://" + n
      if (n.indexOf("file://") === 0 || n.indexOf("image://") === 0) return n
      var themed = Quickshell.iconPath(n, true)
      if (themed && themed.length > 0) return themed
    }
    return Quickshell.iconPath("application-x-executable", true)
  }

  width: size
  height: size
  sourceSize: Qt.size(Math.ceil(size * 2), Math.ceil(size * 2))
  source: resolve()
  asynchronous: true
  smooth: true
  mipmap: true
  fillMode: Image.PreserveAspectFit
}
