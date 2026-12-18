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
  Component.onCompleted: Sys.refresh()

  Rectangle {
    width: parent.width
    height: Win.px(96)
    radius: Win.radiusOverlay
    color: Win.card
    border.width: 1
    border.color: Win.strokeCard
    FluentIcon { id: big; x: Win.px(24); anchors.verticalCenter: parent.verticalCenter; name: Sys.online ? (Sys.wiredConnected ? "desktop" : Sys.networkIcon) : "wifi_off"; size: Win.px(36); color: Win.accent }
    Column {
      anchors.left: big.right
      anchors.leftMargin: Win.px(20)
      anchors.verticalCenter: parent.verticalCenter
      Label { text: Sys.online ? Sys.networkName : page.tr.t("Not connected"); font.pixelSize: Win.subtitle; strong: true }
      Label { text: Sys.online ? page.tr.t("Connected") + (ip.text ? " · " + ip.text : "") : page.tr.t("No internet connection"); secondary: true }
    }
  }
  Probe { id: ip; command: ["sh", "-c", "ip -4 -o route get 1.1.1.1 2>/dev/null | sed -n 's/.* src \\([0-9.]*\\).*/\\1/p'"] }

  SectionTitle { text: "" ; topPadding: Win.px(8) }
  SettingCard {
    icon: Sys.wifiEnabled ? "wifi_1" : "wifi_off"
    title: page.tr.t("Wi-Fi")
    description: Sys.connectedWifi ? page.tr.t("Connected to %1").arg(Sys.connectedWifi.name) : (Sys.wifiEnabled ? page.tr.t("Not connected") : page.tr.t("Off"))
    visible: !!Sys.wifiDevice
    last: false
    Button { visible: Sys.wifiEnabled; anchors.verticalCenter: parent.verticalCenter; text: page.tr.t("Show available networks"); onClicked: page.settings.openPanel("winarchy.quicksettings", { page: "wifi" }) }
    ToggleSwitch { anchors.verticalCenter: parent.verticalCenter; checked: Sys.wifiEnabled; onToggled: function(on) { Sys.setWifi(on) } }
  }
  SettingCard {
    icon: "desktop"
    title: page.tr.t("Ethernet")
    description: Sys.wiredConnected ? page.tr.t("Connected") : page.tr.t("Not connected")
    visible: !!Sys.wiredDevice
    first: !Sys.wifiDevice
    last: false
  }
  SettingCard {
    icon: "airplane"
    title: page.tr.t("Airplane mode")
    description: page.tr.t("Stop all wireless communication")
    first: false
    last: vpns.count === 0
    ToggleSwitch { anchors.verticalCenter: parent.verticalCenter; checked: Sys.airplane; onToggled: function(on) { Sys.setAirplane(on) } }
  }

  SectionTitle { visible: vpns.count > 0; text: page.tr.t("VPN") }
  Repeater {
    id: vpns
    model: vpnList.rows
    delegate: SettingCard {
      required property var modelData
      required property int index
      icon: "shield"
      title: modelData.name
      description: modelData.active ? page.tr.t("Connected") : page.tr.t("Not connected")
      first: index === 0
      last: index === vpns.count - 1
      Button {
        anchors.verticalCenter: parent.verticalCenter
        text: modelData.active ? page.tr.t("Disconnect") : page.tr.t("Connect")
        onClicked: { page.settings.run(["nmcli", "connection", modelData.active ? "down" : "up", "id", modelData.name]); vpnLater.restart() }
      }
    }
  }
  Probe {
    id: vpnList
    command: ["nmcli", "-t", "-f", "NAME,TYPE,ACTIVE", "connection", "show"]
    property var rows: []
    onDone: function(t) {
      rows = t.split("\n").map(function(l) {
        var p = l.replace(/\\:/g, "\u0001").split(":").map(function(x) { return x.replace(/\u0001/g, ":") })
        return { name: p[0], type: p[1], active: p[2] === "yes" }
      }).filter(function(r) { return r.type === "vpn" || r.type === "wireguard" })
    }
  }
  Timer { id: vpnLater; interval: 2500; onTriggered: vpnList.refresh() }

  SectionTitle { text: page.tr.t("Related") }
  SettingCard {
    icon: "settings"
    title: page.tr.t("Advanced network settings")
    description: page.tr.t("Edit connections, DNS and proxies in the network editor")
    clickable: true
    onClicked: page.settings.run(["omarchy-launch-or-focus-tui", "nmtui"])
  }
}
