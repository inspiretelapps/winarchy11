import QtQuick
import Quickshell
import "../../winarchy-common"
import ".."

Column {
  id: page
  property var settings: null
  property var tr: null
  width: parent ? parent.width : 0
  spacing: Win.px(4)

  Rectangle {
    width: parent.width
    height: Win.px(110)
    radius: Win.radiusOverlay
    color: Win.card
    border.width: 1
    border.color: Win.strokeCard
    FluentIcon { id: big; x: Win.px(24); anchors.verticalCenter: parent.verticalCenter; name: "arrow_sync"; size: Win.px(40); color: Win.accent }
    Column {
      anchors.left: big.right
      anchors.leftMargin: Win.px(24)
      anchors.verticalCenter: parent.verticalCenter
      spacing: Win.px(2)
      Label { text: page.tr.t("Omarchy %1").arg(info.version); font.pixelSize: Win.subtitle; strong: true }
      Label { text: info.last ? page.tr.t("Last updated: %1").arg(info.last) : ""; secondary: true }
    }
    Button {
      anchors.right: parent.right
      anchors.rightMargin: Win.px(24)
      anchors.verticalCenter: parent.verticalCenter
      accent: true
      text: page.tr.t("Check for updates")
      onClicked: page.settings.inTerminal("omarchy-update")
    }
  }
  Probe {
    id: info
    command: ["sh", "-c", "omarchy-version 2>/dev/null | cut -d. -f1-3; grep 'starting full system upgrade' /var/log/pacman.log 2>/dev/null | tail -1 | sed 's/^\\[\\([^]]*\\)\\].*/\\1/' | cut -c1-16 | tr T ' '"]
    property string version: text.split("\n")[0] || ""
    property string last: text.split("\n")[1] || ""
  }

  SectionTitle { text: page.tr.t("More options") }
  SettingCard {
    icon: "arrow_sync_circle"
    title: page.tr.t("Snapshots")
    description: page.tr.t("Omarchy takes a snapshot before each update, so an update can be rolled back")
    last: false
    clickable: true
    onClicked: page.settings.run(["omarchy-menu", "summon", "update"])
  }
  SettingCard {
    icon: "window_apps"
    title: page.tr.t("Update Winarchy 11")
    description: page.tr.t("Pull the latest Winarchy from its git repository")
    first: false
    Button { anchors.verticalCenter: parent.verticalCenter; text: page.tr.t("Update"); onClicked: page.settings.inTerminal("winarchy-update") }
  }
}
