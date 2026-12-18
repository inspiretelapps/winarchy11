import QtQuick
import Quickshell
import "../../winarchy-common"
import "../../winarchy-common/Power.js" as Power
import ".."

Column {
  id: page
  property var settings: null
  property var tr: null
  width: parent ? parent.width : 0
  spacing: Win.px(4)

  SectionTitle { text: page.tr.t("Screen lock"); topPadding: 0 }
  SettingCard {
    icon: "lock_closed"
    title: page.tr.t("Lock the screen after")
    description: page.tr.t("When the computer is left idle")
    last: false
    ChoiceButton {
      anchors.verticalCenter: parent.verticalCenter
      value: idle.lock
      options: [60, 120, 300, 600, 900, 1800, 3600].map(function(s) { return { text: page.tr.t("%1 minutes").arg(s / 60), value: s } })
      onChosen: function(v) {
        idle.lock = v
        page.settings.run(["sh", "-c", "f=\"$HOME/.config/omarchy/shell.json\"; t=$(mktemp) && jq --argjson v " + Number(v) + " '.idle.lock = $v' \"$f\" > \"$t\" && cat \"$t\" > \"$f\"; rm -f \"$t\""])
      }
    }
  }
  Probe {
    id: idle
    command: ["sh", "-c", "jq -r '.idle.lock // 300' \"$HOME/.config/omarchy/shell.json\""]
    property int lock: parseInt(text) || 300
  }
  SettingCard {
    icon: "lock_closed"
    title: page.tr.t("Lock now")
    first: false
    Button { anchors.verticalCenter: parent.verticalCenter; text: page.tr.t("Lock"); onClicked: page.settings.run(Power.lock) }
  }

  SectionTitle { text: page.tr.t("Security") }
  SettingCard {
    icon: "shield"
    title: page.tr.t("Device encryption")
    description: status.crypt ? page.tr.t("On: the disk is encrypted with LUKS") : page.tr.t("No encrypted disk found")
    last: false
  }
  SettingCard {
    icon: "shield"
    title: page.tr.t("Firewall")
    description: status.firewall
    first: false
    last: false
  }
  SettingCard {
    icon: "fingerprint"
    title: page.tr.t("Security tools")
    description: page.tr.t("Passwords, fingerprint, sudo and Secure Boot, from Omarchy's menu")
    first: false
    clickable: true
    onClicked: page.settings.run(["omarchy-menu", "summon", "setup.security"])
  }
  Probe {
    id: status
    command: ["sh", "-c", "lsblk -rno TYPE | grep -qx crypt && echo crypt=yes || echo crypt=no; if systemctl is-active -q ufw 2>/dev/null; then echo fw=ufw; elif systemctl is-active -q firewalld 2>/dev/null; then echo fw=firewalld; elif systemctl is-active -q nftables 2>/dev/null; then echo fw=nftables; else echo fw=none; fi"]
    property bool crypt: /crypt=yes/.test(text)
    property string firewall: {
      var m = /fw=(\w+)/.exec(text)
      if (!m || m[1] === "none") return page.tr ? page.tr.t("No firewall service is running") : ""
      return page.tr.t("On (%1)").arg(m[1])
    }
  }
}
