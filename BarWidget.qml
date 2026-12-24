import QtQuick
import qs.Commons as Commons
import qs.Ui

// The button the marketplace plugin adds. It does nothing on its own: a click
// opens bin/winarchy-setup in a terminal, which explains and asks first.
BarWidget {
  id: root
  moduleName: "io.github.inspiretelapps.winarchy11"
  implicitWidth: vertical ? barSize : button.implicitWidth
  implicitHeight: vertical ? button.implicitHeight : barSize

  readonly property string setup: decodeURIComponent(String(Qt.resolvedUrl("bin/winarchy-setup")).replace(/^file:\/\//, ""))
  readonly property color ink: bar ? bar.barForeground : Commons.Color.foreground
  readonly property int iconSize: Math.round(Commons.Style.font.body * 1.15)

  Commons.Translations { id: strings; directory: Qt.resolvedUrl("i18n") }

  WidgetButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    hasVisualContent: true
    fixedWidth: root.iconSize + 2 * horizontalMargin
    fixedHeight: root.iconSize + 2 * verticalPadding
    tooltipText: strings.t("tooltip")
    // The launcher hands its words to a shell once more, hence quoted twice.
    onPressed: function(mouseButton) {
      if (root.bar) root.bar.run("omarchy-launch-floating-terminal-with-presentation "
        + Commons.Util.shellQuote(Commons.Util.shellQuote(root.setup)))
    }

    Image {
      anchors.centerIn: parent
      width: root.iconSize
      height: root.iconSize
      sourceSize: Qt.size(width * 2, height * 2)
      source: Qt.resolvedUrl("plugins/winarchy.taskbar/start-"
        + (root.ink.hslLightness > 0.5 ? "dark" : "light") + ".svg")
    }
  }
}
