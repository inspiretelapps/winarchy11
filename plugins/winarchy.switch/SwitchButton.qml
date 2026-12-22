import QtQuick
import QtQuick.Window
import qs.Commons
import qs.Ui
import "../winarchy-common"

// Winarchy's button on the Omarchy bar: one click to the Windows 11 desktop.
// It runs in a terminal, because the first time `winarchy switch` says what it
// will change and asks before it touches anything.
BarWidget {
  id: root
  implicitWidth: vertical ? barSize : button.implicitWidth
  implicitHeight: vertical ? button.implicitHeight : barSize

  Translations { id: tr; directory: Qt.resolvedUrl("i18n") }

  readonly property string command: decodeURIComponent(String(Qt.resolvedUrl("../../bin/winarchy")).replace(/^file:\/\//, ""))

  WidgetButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    hasVisualContent: true
    fixedWidth: root.vertical ? root.barSize : logo.width + 2 * Style.spaceReal(8.5)
    fixedHeight: root.vertical ? logo.height + 2 * Style.spaceReal(8.5) : root.barSize
    tooltipText: tr.t(Mode.windows ? "toOmarchy" : "toWindows")
    onPressed: function(which) {
      if (which === Qt.LeftButton)
        root.bar.run("omarchy-launch-floating-terminal-with-presentation " + Util.shellQuote(Util.shellQuote(root.command) + " switch"))
    }

    Image {
      id: logo
      anchors.centerIn: parent
      width: Math.round(root.barSize * 0.5)
      height: width
      source: Qt.resolvedUrl("../winarchy.taskbar/" + (Win.luminance(root.bar ? root.bar.barForeground : Color.foreground) > 0.5 ? "start-dark.svg" : "start-light.svg"))
      sourceSize: Qt.size(width * Screen.devicePixelRatio, height * Screen.devicePixelRatio)
    }
  }
}
