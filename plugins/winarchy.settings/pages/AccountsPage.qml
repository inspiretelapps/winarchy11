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
    height: Win.px(120)
    radius: Win.radiusOverlay
    color: Win.card
    border.width: 1
    border.color: Win.strokeCard
    Avatar { id: pic; x: Win.px(24); anchors.verticalCenter: parent.verticalCenter; size: Win.px(80) }
    Column {
      anchors.left: pic.right
      anchors.leftMargin: Win.px(24)
      anchors.verticalCenter: parent.verticalCenter
      Label { text: who.name; font.pixelSize: Win.subtitle; strong: true }
      Label { text: who.login; secondary: true }
      Label { text: who.admin ? page.tr.t("Administrator · Local account") : page.tr.t("Local account"); secondary: true; font.pixelSize: Win.caption }
    }
  }
  Probe {
    id: who
    command: ["sh", "-c", "id -un; getent passwd $(id -un) | cut -d: -f5 | cut -d, -f1; id -Gn"]
    property string login: text.split("\n")[0] || ""
    property string name: (text.split("\n")[1] || "") || (login.charAt(0).toUpperCase() + login.slice(1))
    property bool admin: / wheel( |$)/.test(" " + (text.split("\n")[2] || ""))
  }

  SectionTitle { text: page.tr.t("Account settings") }
  SettingCard {
    icon: "image"
    title: page.tr.t("Your picture")
    description: page.tr.t("Saved as ~/.face, which login screens and apps also use")
    last: false
    Button { anchors.verticalCenter: parent.verticalCenter; text: page.tr.t("Browse files"); onClicked: page.settings.run(["winarchy", "files", Quickshell.env("HOME") + "/Pictures"]) }
  }
  SettingCard {
    icon: "key"
    title: page.tr.t("Password")
    description: page.tr.t("Change the password you sign in and unlock with")
    first: false
    last: false
    Button { anchors.verticalCenter: parent.verticalCenter; text: page.tr.t("Change"); onClicked: page.settings.inTerminal("passwd") }
  }
  SettingCard {
    icon: "fingerprint"
    title: page.tr.t("Fingerprint")
    description: page.tr.t("Unlock and confirm with your fingerprint, where the computer has a reader")
    first: false
    last: false
    Button { anchors.verticalCenter: parent.verticalCenter; text: page.tr.t("Set up"); onClicked: page.settings.inTerminal("omarchy-security-fingerprint") }
  }
  SettingCard {
    icon: "lock_closed"
    title: page.tr.t("Sign-in options")
    description: page.tr.t("Screen lock and idle time")
    first: false
    clickable: true
    onClicked: page.settings.page = "privacy"
  }
}
