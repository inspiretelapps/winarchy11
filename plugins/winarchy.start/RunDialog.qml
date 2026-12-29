import QtQuick
import Quickshell
import "../winarchy-common"

// Win + R: the Run dialog, bottom left like Windows. A command runs as
// typed; a path, ~/path or URL opens in its default app.
Flyout {
  id: run
  property var start: null

  align: "left"
  namespace: "winarchy-run"
  cardWidth: Win.px(420)
  cardHeight: Win.px(184)
  cardColor: Win.solid
  rise: Win.px(16)
  quick: true
  onDismissed: start.dismiss()

  function reset() {
    var history = Prefs.get("runHistory") || []
    field.text = history.length > 0 ? history[0] : ""
    Qt.callLater(function() { field.input.forceActiveFocus(); field.input.selectAll() })
  }

  function go() {
    var cmd = field.text.trim()
    if (!cmd) return
    var history = (Prefs.get("runHistory") || []).filter(function(c) { return c !== cmd })
    history.unshift(cmd)
    Prefs.set("runHistory", history.slice(0, 20))
    start.dismiss()
    var home = Quickshell.env("HOME")
    if (/^[a-z][a-z0-9+.-]*:\/\//i.test(cmd) || /^www\./i.test(cmd))
      Quickshell.execDetached(["xdg-open", /^www\./i.test(cmd) ? "https://" + cmd : cmd])
    else if (cmd.charAt(0) === "/" || cmd.indexOf("~/") === 0 || cmd === "~")
      Quickshell.execDetached(["xdg-open", cmd.replace(/^~/, home)])
    else
      Quickshell.execDetached(["omarchy-launch-app", "--", "sh", "-c", cmd])
  }

  Item {
    anchors.fill: parent
    anchors.margins: Win.px(20)

    Row {
      id: head
      spacing: Win.px(12)
      FluentIcon { name: "open"; size: Win.px(28); color: Win.accent }
      Label {
        width: run.card.width - Win.px(40) - Win.px(40)
        text: run.start.strings.t("runHint")
        wrapMode: Text.WordWrap
        maximumLineCount: 3
        font.pixelSize: Win.caption + 1
      }
    }
    Row {
      id: openRow
      anchors.top: head.bottom
      anchors.topMargin: Win.px(16)
      spacing: Win.px(12)
      Label { text: run.start.strings.t("openLabel"); anchors.verticalCenter: parent.verticalCenter }
      RunField {
        id: field
        width: run.card.width - Win.px(40) - Win.px(56)
        onAccepted: run.go()
        onEscaped: run.start.dismiss()
      }
    }
    Row {
      anchors.right: parent.right
      anchors.bottom: parent.bottom
      spacing: Win.px(8)
      Button { text: run.start.strings.t("ok"); accent: true; onClicked: run.go() }
      Button { text: run.start.strings.t("cancel"); onClicked: run.start.dismiss() }
    }
  }
}
