import QtQuick
import qs.Ui
import "../winarchy-common"
import "../winarchy.tray"

// The hidden-icons chevron as a widget of its own, so that other widgets can
// stand between it and the network icon, as apps' own icons do on Windows.
// Without it on the bar, winarchy.tray draws the chevron itself.
BarWidget {
  id: root
  moduleName: "winarchy.overflow"
  implicitWidth: icons.hasIcons ? icons.width + Win.px(2) : 0
  implicitHeight: barSize

  BarLock { widget: root }
  HiddenIcons {
    id: icons
    bar: root.bar
    anchors.verticalCenter: parent.verticalCenter
  }
}
