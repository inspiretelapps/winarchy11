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
  property string filter: ""

  SectionTitle { text: page.tr.t("Default apps"); topPadding: 0 }
  Repeater {
    model: [
      { key: "browser", icon: "globe", name: page.tr.t("Web browser") },
      { key: "terminal", icon: "window", name: page.tr.t("Terminal") },
      { key: "editor", icon: "edit", name: page.tr.t("Text editor") }
    ]
    delegate: SettingCard {
      required property var modelData
      required property int index
      icon: modelData.icon
      title: modelData.name
      description: defaults.value(modelData.key)
      first: index === 0
      last: index === 2
    }
  }
  Probe {
    id: defaults
    command: ["sh", "-c", "echo browser=$(omarchy-default-browser 2>/dev/null | head -1); echo terminal=$(omarchy-default-terminal 2>/dev/null | head -1); echo editor=$(omarchy-default-editor 2>/dev/null | head -1)"]
    function value(key) {
      var m = new RegExp("^" + key + "=(.*)$", "m").exec(text)
      return m && m[1] ? m[1] : ""
    }
  }
  Label {
    width: parent.width
    text: page.tr.t("Change these with 'omarchy default browser', 'omarchy default terminal' or 'omarchy default editor'.")
    secondary: true
    font.pixelSize: Win.caption
    wrapMode: Text.Wrap
    topPadding: Win.px(4)
  }

  SectionTitle { text: page.tr.t("Installed apps") }
  Row {
    width: parent.width
    spacing: Win.px(8)
    SearchBox {
      width: Win.px(300); height: Win.px(34)
      placeholder: page.tr.t("Search apps")
      onTextChanged: page.filter = text
    }
    Button { text: page.tr.t("Install apps"); onClicked: page.settings.run(["omarchy-menu", "summon", "install"]) }
    Button { text: page.tr.t("Remove apps"); onClicked: page.settings.run(["omarchy-menu", "summon", "remove"]) }
  }
  Item { width: 1; height: Win.px(8) }
  Repeater {
    id: apps
    model: {
      var q = page.filter.toLowerCase()
      return DesktopEntries.applications.values
        .filter(function(e) { return !e.noDisplay && (!q || String(e.name).toLowerCase().indexOf(q) >= 0) })
        .sort(function(a, b) { return String(a.name).localeCompare(String(b.name)) })
        .slice(0, 60)
    }
    delegate: SettingCard {
      required property var modelData
      required property int index
      image: Win.appIcon([modelData.icon]) || Quickshell.iconPath(modelData.icon || "application-x-executable", true)
      title: modelData.name
      description: modelData.genericName || modelData.comment || ""
      first: index === 0
      last: index === apps.count - 1
      Button { anchors.verticalCenter: parent.verticalCenter; text: page.tr.t("Open"); onClicked: modelData.execute() }
    }
  }
}
