import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Networking
import "../winarchy-common"

// The Wi-Fi list: networks by signal, the connected one first. Clicking a
// network opens it with Connect / Disconnect; a secured network that has no
// saved profile asks for its key, which goes to NetworkManager over stdin.
Item {
  id: page
  property var tr: null
  signal back()
  signal more()

  property string expandedSsid: ""
  property string busySsid: ""
  property string failedSsid: ""
  property string askingSsid: ""

  function reset() { expandedSsid = ""; askingSsid = ""; failedSsid = "" }

  function secured(net) { return net.security !== WifiSecurityType.Open && net.security !== WifiSecurityType.Owe }

  readonly property var networks: {
    var seen = {}
    var out = []
    var list = Sys.wifiNetworks.slice()
    list.sort(function(a, b) {
      if (a.connected !== b.connected) return a.connected ? -1 : 1
      return b.signalStrength - a.signalStrength
    })
    for (var i = 0; i < list.length; i++) {
      var n = list[i]
      if (!n.name || seen[n.name]) continue
      seen[n.name] = true
      out.push(n)
    }
    return out
  }

  function signalIcon(s) {
    return s > 0.75 ? "wifi_1" : s > 0.5 ? "wifi_2" : s > 0.25 ? "wifi_3" : "wifi_4"
  }

  function connect(net, password) {
    failedSsid = ""
    busySsid = net.name
    var cmd = ["omarchy-network-wifi", "connect"]
    if (password !== undefined) cmd.push("--password-stdin")
    if (Sys.wifiDevice && Sys.wifiDevice.name) { cmd.push("--interface"); cmd.push(Sys.wifiDevice.name) }
    cmd.push("--"); cmd.push(net.name)
    action.secret = password !== undefined ? password : ""
    action.sendSecret = password !== undefined
    action.ssid = net.name
    action.command = cmd
    action.running = true
  }
  function disconnect(net) {
    busySsid = net.name
    action.sendSecret = false
    action.ssid = net.name
    action.command = Sys.wifiDevice && Sys.wifiDevice.name
      ? ["omarchy-network-wifi", "disconnect", "--", Sys.wifiDevice.name]
      : ["omarchy-network-wifi", "disconnect"]
    action.running = true
  }

  Process {
    id: action
    property string ssid: ""
    property string secret: ""
    property bool sendSecret: false
    stdinEnabled: true
    onStarted: {
      if (sendSecret) write(secret + "\n")
      secret = ""
      sendSecret = false
    }
    onExited: function(code) {
      if (code !== 0 && action.command[1] === "connect") page.failedSsid = action.ssid
      else page.askingSsid = ""
      page.busySsid = ""
    }
  }

  PageHeader {
    id: header
    width: parent.width
    title: page.tr.t("wifi")
    showSwitch: !!Sys.wifiDevice
    checked: Sys.wifiEnabled
    onBack: page.back()
    onToggled: function(on) { Sys.setWifi(on) }
  }

  Label {
    visible: !Sys.wifiEnabled || page.networks.length === 0
    anchors.centerIn: list
    text: Sys.wifiEnabled ? page.tr.t("noNetworks") : page.tr.t("wifiIsOff")
    secondary: true
  }

  ListView {
    id: list
    anchors.top: header.bottom
    anchors.bottom: moreLink.top
    x: Win.px(8)
    width: parent.width - Win.px(16)
    clip: true
    visible: Sys.wifiEnabled
    spacing: Win.px(2)
    model: page.networks
    boundsBehavior: Flickable.StopAtBounds
    delegate: ListRow {
      id: row
      required property var modelData
      width: list.width
      readonly property string ssid: modelData.name
      readonly property bool asking: page.askingSsid === ssid
      icon: page.signalIcon(modelData.signalStrength)
      iconFilled: modelData.connected
      title: ssid
      detail: page.busySsid === ssid ? page.tr.t("connecting")
        : page.failedSsid === ssid ? page.tr.t("failed")
        : modelData.connected ? (page.secured(modelData) ? page.tr.t("connectedSecured") : page.tr.t("connected"))
        : (page.secured(modelData) ? page.tr.t("secured") : page.tr.t("open"))
      expanded: page.expandedSsid === ssid
      extraHeight: asking ? Win.px(96) : Win.px(48)
      onClicked: page.expandedSsid = page.expandedSsid === ssid ? "" : ssid
      extra: Component {
        Item {
          // Password entry.
          Column {
            visible: row.asking
            width: parent.width
            spacing: Win.px(8)
            Label { text: page.tr.t("password"); font.pixelSize: Win.caption }
            Rectangle {
              width: parent.width
              height: Win.px(32)
              radius: Win.radiusControl
              color: Win.inputActive
              border.width: 1
              border.color: Win.stroke
              TextInput {
                id: pw
                anchors.fill: parent
                anchors.leftMargin: Win.px(10)
                anchors.rightMargin: Win.px(10)
                verticalAlignment: TextInput.AlignVCenter
                echoMode: TextInput.Password
                color: Win.text
                font.family: Win.fontFamily
                font.pixelSize: Win.body
                Component.onCompleted: if (row.asking) forceActiveFocus()
                onAccepted: if (text.length > 0) page.connect(row.modelData, text)
                Keys.onEscapePressed: page.askingSsid = ""
              }
              Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 2; color: Win.accent }
            }
          }
          Row {
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.bottomMargin: Win.px(8)
            spacing: Win.px(8)
            Button {
              visible: row.asking
              text: page.tr.t("cancel")
              onClicked: page.askingSsid = ""
            }
            Button {
              accent: true
              width: Win.px(120)
              text: row.modelData.connected ? page.tr.t("disconnect") : (row.asking ? page.tr.t("next") : page.tr.t("connect"))
              onClicked: {
                var net = row.modelData
                if (net.connected) page.disconnect(net)
                else if (row.asking) { if (pw.text.length > 0) page.connect(net, pw.text) }
                else if (page.secured(net) && !net.known) page.askingSsid = row.ssid
                else page.connect(net)
              }
            }
          }
        }
      }
    }
  }

  MoreLink {
    id: moreLink
    anchors.bottom: parent.bottom
    text: page.tr.t("moreWifi")
    onClicked: page.more()
  }
}
