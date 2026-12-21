import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons as Commons
import "../winarchy-common"

// The connection card in Quick Settings: network, signal, ping, packet loss,
// live transfer rates, totals, IP address and gateway, from the same command
// Omarchy's own network panel reads. It polls for as long as it exists, so
// Quick Settings loads it only while the flyout is on screen.
Rectangle {
  id: stats

  Commons.Translations { id: tr; directory: Qt.resolvedUrl("i18n") }

  readonly property string none: "--"
  readonly property int pingWindow: 24    // samples packet loss is counted over
  readonly property int pingAverage: 5    // samples the shown ping averages

  property var info: ({})
  property var pings: []                  // ms, or null for a lost probe
  property real downRate: -1
  property real upRate: -1
  property var _last: null                // { iface, rx, tx, time }

  readonly property bool onWifi: info.type === "wifi"
  // Something else carries the traffic while Wi-Fi is connected: a VPN.
  readonly property bool tunnel: !!info.iface && !onWifi && !Sys.wiredConnected
  readonly property real dbm: parseFloat(info.signal_dbm)
  // Windows' own scale: -50 dBm and better is 100%, -100 dBm is 0%.
  readonly property int signalPercent: onWifi && isFinite(dbm) ? Math.max(0, Math.min(100, Math.round(2 * (dbm + 100)))) : -1
  readonly property color signalColor: signalPercent >= 60 ? Win.success : signalPercent >= 40 ? Win.caution : Win.danger

  readonly property string linkLine: {
    if (!Sys.online) return tr.t("notConnected")
    var parts = []
    if (tunnel) parts.push(tr.t("viaInterface").arg(info.iface))
    var band = bandName(parseFloat(info.freq))
    if (band) parts.push(band)
    var speed = parseFloat(onWifi ? info.bitrate : info.speed)
    if (speed > 0) parts.push(number(speed) + " Mbps")
    return parts.length > 0 ? parts.join(" · ") : tr.t("connected")
  }
  readonly property real pingMs: {
    var good = pings.slice(-pingAverage).filter(function(p) { return p !== null })
    return good.length > 0 ? good.reduce(function(a, b) { return a + b }, 0) / good.length : -1
  }
  readonly property int lossPercent: pings.length > 0
    ? Math.round(100 * pings.filter(function(p) { return p === null }).length / pings.length) : -1

  function number(v, decimals) { return Commons.I18n.formatNumber(decimals ? v : Math.round(v), decimals || 0) }
  function bandName(mhz) {
    if (mhz >= 2400 && mhz < 2500) return number(2.4, 1) + " GHz"
    if (mhz >= 4900 && mhz < 5925) return number(5) + " GHz"
    if (mhz >= 5925 && mhz < 7125) return number(6) + " GHz"
    return ""
  }
  function bytes(n) {
    if (!(n >= 0)) return none
    if (n < 1024) return number(n) + " B"
    if (n < 1048576) return number(n / 1024, 1) + " KB"
    if (n < 1073741824) return number(n / 1048576, 1) + " MB"
    return number(n / 1073741824, 2) + " GB"
  }
  function rate(n) { return n >= 0 ? bytes(n) + "/s" : none }

  function update(raw) {
    var next = {}
    String(raw).split("\n").forEach(function(line) {
      var tab = line.indexOf("\t")
      if (tab > 0) next[line.slice(0, tab)] = line.slice(tab + 1).trim()
    })
    var now = Date.now() / 1000
    var rx = parseFloat(next.rx_bytes), tx = parseFloat(next.tx_bytes)
    var same = !!_last && _last.iface === next.iface
    if (same && now > _last.time) {
      downRate = Math.max(0, (rx - _last.rx) / (now - _last.time))
      upRate = Math.max(0, (tx - _last.tx) / (now - _last.time))
    } else {
      downRate = -1
      upRate = -1
    }
    _last = next.iface ? { iface: next.iface, rx: rx, tx: tx, time: now } : null

    var samples = same ? pings.slice() : []
    if (next.internet_ping_ms !== undefined) {
      var ms = parseFloat(next.internet_ping_ms)
      samples.push(isFinite(ms) ? ms : null)
    }
    pings = samples.slice(-pingWindow)
    info = next
  }

  Process {
    id: probe
    running: true
    command: ["omarchy-network-status", "--verbose"]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: stats.update(text)
    }
  }
  Timer {
    interval: 1500
    running: true
    repeat: true
    onTriggered: if (!probe.running) probe.running = true
  }

  implicitHeight: body.implicitHeight + Win.px(24)
  radius: Win.radiusControl + 2
  color: Win.card
  border.width: 1
  border.color: Win.strokeCard

  // A label over its value. With `copyText`, a click copies it.
  component Stat: SubtleButton {
    id: stat
    property string label: ""
    property string value: ""
    property string copyText: ""
    property bool warn: false
    property bool copied: false
    width: (body.width + Win.px(8)) / 2
    height: Win.px(38)
    hoverEnabled: copyText !== ""
    mouseArea.enabled: copyText !== ""
    mouseArea.cursorShape: copyText !== "" ? Qt.PointingHandCursor : Qt.ArrowCursor
    onClicked: {
      Quickshell.execDetached(["wl-copy", "--", copyText])
      copied = true
      copiedTimer.restart()
    }
    Timer { id: copiedTimer; interval: 1200; onTriggered: stat.copied = false }
    Column {
      anchors.left: parent.left
      anchors.right: parent.right
      anchors.leftMargin: Win.px(8)
      anchors.rightMargin: Win.px(4)
      anchors.verticalCenter: parent.verticalCenter
      Label { width: parent.width; text: stat.label; secondary: true; font.pixelSize: Win.px(11) }
      Label {
        width: parent.width
        text: stat.copied ? tr.t("copied") : stat.value
        font.pixelSize: Win.px(13)
        color: stat.warn ? Win.danger : Win.text
      }
    }
    FluentIcon {
      visible: stat.hovered && !stat.copied
      anchors.right: parent.right
      anchors.rightMargin: Win.px(8)
      anchors.verticalCenter: parent.verticalCenter
      name: "copy"
      size: Win.px(14)
      color: Win.textSecondary
    }
  }

  Column {
    id: body
    x: Win.px(14)
    y: Win.px(12)
    width: parent.width - Win.px(28)
    spacing: Win.px(8)

    // Network name and link on the left, signal strength on the right.
    Item {
      width: parent.width
      height: Win.px(38)
      Column {
        anchors.left: parent.left
        anchors.right: signalBox.left
        anchors.rightMargin: Win.px(8)
        anchors.verticalCenter: parent.verticalCenter
        Label { width: parent.width; text: Sys.networkName || tr.t("wifi"); strong: true }
        Label { width: parent.width; text: stats.linkLine; secondary: true; font.pixelSize: Win.caption }
      }
      Column {
        id: signalBox
        visible: stats.signalPercent >= 0
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        Label { anchors.right: parent.right; text: stats.number(stats.signalPercent) + "%"; strong: true }
        Label { anchors.right: parent.right; text: tr.t("signal").arg(stats.number(stats.dbm)); secondary: true; font.pixelSize: Win.caption }
      }
    }

    Rectangle {
      visible: stats.signalPercent >= 0
      width: parent.width
      height: Win.px(4)
      radius: height / 2
      color: Win.dark ? Qt.rgba(1, 1, 1, 0.14) : Qt.rgba(0, 0, 0, 0.10)
      Rectangle {
        height: parent.height
        radius: parent.radius
        color: stats.signalColor
        width: Math.max(height, parent.width * stats.signalPercent / 100)
        Behavior on width { NumberAnimation { duration: Win.duration(220); easing.type: Easing.OutCubic } }
      }
    }

    // Pulled out by the cells' own padding, so labels line up with the name.
    Grid {
      visible: Sys.online
      x: -Win.px(8)
      columns: 2
      columnSpacing: Win.px(8)
      Stat { label: tr.t("ping"); value: stats.pings.length === 0 ? stats.none : stats.pingMs >= 0 ? stats.number(stats.pingMs, stats.pingMs < 10 ? 1 : 0) + " ms" : tr.t("timeout"); warn: stats.lossPercent === 100 }
      Stat { label: tr.t("packetLoss"); value: stats.lossPercent >= 0 ? stats.number(stats.lossPercent) + "%" : stats.none; warn: stats.lossPercent > 0 }
      Stat { label: tr.t("receiving"); value: stats.rate(stats.downRate) }
      Stat { label: tr.t("sending"); value: stats.rate(stats.upRate) }
      Stat { label: tr.t("downloaded"); value: stats.bytes(parseFloat(stats.info.rx_bytes)) }
      Stat { label: tr.t("uploaded"); value: stats.bytes(parseFloat(stats.info.tx_bytes)) }
      Stat { label: tr.t("ipAddress"); value: stats.info.ip || stats.none; copyText: stats.info.ip || "" }
      Stat { label: tr.t("gateway"); value: stats.info.gateway || stats.none; copyText: stats.info.gateway || "" }
    }
  }
}
