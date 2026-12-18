import QtQuick
import Quickshell
import qs.Commons as Commons
import "../../winarchy-common"
import ".."

Column {
  id: page
  property var settings: null
  property var tr: null
  width: parent ? parent.width : 0
  spacing: Win.px(4)
  property date now: new Date()
  Timer { interval: 1000; repeat: true; running: true; onTriggered: page.now = new Date() }

  Label {
    text: Win.formatTime(page.now)
    font.pixelSize: Win.title + 8
    font.weight: Font.DemiBold
  }
  Label {
    text: page.now.toLocaleDateString(Qt.locale(Commons.I18n.formatLocale), Locale.LongFormat)
    secondary: true
    bottomPadding: Win.px(12)
  }

  SettingCard {
    icon: "clock"
    title: page.tr.t("Set the time automatically")
    description: page.tr.t("Keep the clock in step with internet time servers")
    last: false
    ToggleSwitch {
      anchors.verticalCenter: parent.verticalCenter
      checked: clock.ntp
      onToggled: function(on) { page.settings.run(["timedatectl", "set-ntp", on ? "true" : "false"]); clockLater.restart() }
    }
  }
  SettingCard {
    icon: "globe_clock"
    title: page.tr.t("Time zone")
    description: clock.zone
    first: false
    Button { anchors.verticalCenter: parent.verticalCenter; text: page.tr.t("Change"); onClicked: page.settings.run(["omarchy-menu-timezone"]) }
  }
  Probe {
    id: clock
    command: ["timedatectl", "show", "-p", "Timezone", "-p", "NTP"]
    property string zone: (/Timezone=(.*)/.exec(text) || [])[1] || ""
    property bool ntp: /NTP=yes/.test(text)
  }
  Timer { id: clockLater; interval: 1500; onTriggered: clock.refresh() }

  SectionTitle { text: page.tr.t("Language & region") }
  SettingCard {
    icon: "local_language"
    title: page.tr.t("Display language")
    description: page.tr.t("Omarchy's menus, the shell and apps that follow it")
    last: false
    Label { anchors.verticalCenter: parent.verticalCenter; text: languages.nameOf(language.text.split("\n")[0]); secondary: true }
    Button { anchors.verticalCenter: parent.verticalCenter; text: page.tr.t("Change"); onClicked: page.settings.run(["omarchy-menu", "summon", "setup.region.language"]) }
  }
  Probe { id: language; command: ["omarchy-language"] }
  Probe {
    id: languages
    command: ["omarchy-language", "list"]
    function nameOf(code) {
      var rows = text.split("\n")
      for (var i = 0; i < rows.length; i++) {
        var p = rows[i].split("\t")
        if (p[1] === code) return p[0] === p[2] ? p[0] : p[0] + " (" + p[2] + ")"
      }
      return code
    }
  }
  SettingCard {
    icon: "clock"
    title: page.tr.t("Time format")
    description: page.tr.t("On the taskbar, in notifications and in Start")
    first: false
    last: false
    ChoiceButton {
      anchors.verticalCenter: parent.verticalCenter
      value: Prefs.get("timeFormat")
      options: [
        { text: page.tr.t("24-hour (%1)").arg(page.now.toLocaleTimeString(Qt.locale(Commons.I18n.formatLocale), "HH:mm")), value: "HH:mm" },
        { text: page.tr.t("12-hour (%1)").arg(page.now.toLocaleTimeString(Qt.locale(Commons.I18n.formatLocale), "h:mm AP")), value: "h:mm AP" },
        { text: page.tr.t("Same as the display language"), value: "" }
      ]
      onChosen: function(v) { Prefs.set("timeFormat", v) }
    }
  }
  SettingCard {
    icon: "calendar_ltr"
    title: page.tr.t("Short date")
    description: page.tr.t("How dates are written on the taskbar and in lists")
    first: false
    last: false
    ChoiceButton {
      anchors.verticalCenter: parent.verticalCenter
      value: Prefs.get("dateFormat")
      options: ["dd/MM/yy", "dd/MM/yyyy", "dd.MM.yyyy", "yyyy-MM-dd", "MM/dd/yy", ""].map(function(f) {
        return { text: f ? page.now.toLocaleDateString(Qt.locale(Commons.I18n.formatLocale), f) : page.tr.t("Same as the display language"), value: f }
      })
      onChosen: function(v) { Prefs.set("dateFormat", v) }
    }
  }
  SettingCard {
    icon: "keyboard"
    title: page.tr.t("Keyboard layouts")
    description: page.tr.t("Switch between them with Win + Space")
    first: false
    Button { anchors.verticalCenter: parent.verticalCenter; text: page.tr.t("Change"); onClicked: page.settings.inTerminal("omarchy-setup-keyboard") }
  }
}
