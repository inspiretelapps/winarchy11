import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Bluetooth
import Quickshell.Networking
import qs.Commons as Commons
import "../winarchy-common"

// Windows 11 Quick Settings, above the tray: toggles for Wi-Fi, Bluetooth,
// airplane mode, night light, do not disturb and accessibility, brightness
// and volume sliders, and the battery. Every control reads and changes the
// real system state.
//
// Payload: {"page": "main" | "wifi" | "bluetooth" | "audio" | "access"}.
Item {
  id: root

  property var shell: null
  property var manifest: null
  property bool opened: false
  property string page: "main"

  readonly property string pluginId: (root.manifest && root.manifest.id) || "winarchy.quicksettings"

  Commons.Translations { id: tr; directory: Qt.resolvedUrl("i18n") }

  function open(payloadJson) {
    var payload = {}
    try { payload = JSON.parse(payloadJson || "{}") || {} } catch (e) { payload = {} }
    root.page = ["wifi", "bluetooth", "audio", "access"].indexOf(payload.page) >= 0 ? payload.page : "main"
    Sys.refresh()
    access.refresh()
    root.opened = true
  }
  function close() {
    root.opened = false
    wifiPage.reset()
    if (Sys.wifiDevice && Sys.wifiDevice.scannerEnabled) Sys.wifiDevice.scannerEnabled = false
    if (Sys.btAdapter && Sys.btAdapter.discovering) Sys.btAdapter.discovering = false
  }
  function dismiss() {
    root.close()
    if (root.shell && typeof root.shell.hide === "function") root.shell.hide(root.pluginId)
  }
  function settings(page) {
    root.dismiss()
    Quickshell.execDetached(["omarchy-shell", "shell", "toggle", "winarchy.settings", JSON.stringify({ page: page })])
  }

  // Scanning only while a list is on screen.
  function updateScan() {
    var wifi = root.opened && root.page === "wifi"
    var bt = root.opened && root.page === "bluetooth"
    if (Sys.wifiDevice && Sys.wifiDevice.scannerEnabled !== wifi) Sys.wifiDevice.scannerEnabled = wifi
    if (Sys.btAdapter && Sys.btEnabled && Sys.btAdapter.discovering !== bt) Sys.btAdapter.discovering = bt
  }
  onPageChanged: updateScan()
  onOpenedChanged: updateScan()
  Connections {
    target: Sys
    function onWifiDeviceChanged() { root.updateScan() }
    function onBtAdapterChanged() { root.updateScan() }
  }

  // Accessibility state that lives in Hyprland.
  QtObject {
    id: access
    property bool magnifier: false
    property bool animations: true
    function refresh() { accessProc.running = true }
    function setMagnifier(on) {
      magnifier = on
      Quickshell.execDetached(["hyprctl", "keyword", "cursor:zoom_factor", on ? "2" : "1"])
    }
    function setAnimations(on) {
      animations = on
      Quickshell.execDetached(["omarchy-toggle-animations", on ? "on" : "off"])
    }
  }
  Process {
    id: accessProc
    command: ["sh", "-c", "hyprctl getoption cursor:zoom_factor -j; hyprctl getoption animations:enabled -j"]
    stdout: StdioCollector {
      onStreamFinished: {
        var parts = String(text).replace(/}\s*{/g, "}\n{").split("\n")
        try { access.magnifier = Number(JSON.parse(parts[0]).float) > 1.01 } catch (e) {}
        try { var a = JSON.parse(parts[1]); access.animations = a.bool !== undefined ? !!a.bool : !!a.int } catch (e) {}
      }
    }
  }

  readonly property real cardW: Win.px(360)
  readonly property real pad: Win.px(20)
  readonly property real footerH: Win.px(48)
  readonly property real mainH: Win.px(20) + 2 * (Win.px(78) + Win.px(8)) + Win.px(4) + 2 * Win.px(48) + Win.px(12) + root.footerH

  Flyout {
    id: flyout
    open: root.opened
    align: "right"
    namespace: "winarchy-quicksettings"
    cardWidth: root.cardW
    cardHeight: root.page === "main" ? root.mainH : Math.max(root.mainH, Win.px(420))
    cardColor: Win.acrylic
    onDismissed: root.dismiss()

    Item {
      anchors.fill: parent
      focus: true
      Keys.onEscapePressed: root.page !== "main" ? root.page = "main" : root.dismiss()

      // ------------------------------------------------------------ main
      Item {
        id: mainPage
        anchors.fill: parent
        visible: root.page === "main"

        Grid {
          id: tiles
          x: root.pad
          y: Win.px(20)
          columns: 3
          columnSpacing: (root.cardW - 2 * root.pad - 3 * Win.px(96)) / 2
          rowSpacing: Win.px(8)

          QsTile {
            icon: Sys.wifiEnabled && !Sys.airplane ? Sys.networkIcon : "wifi_off"
            label: Sys.wifiEnabled && Sys.connectedWifi ? Sys.connectedWifi.name : (Sys.wiredConnected ? "Ethernet" : tr.t("wifi"))
            checked: Sys.wifiEnabled
            more: true
            available: !!Sys.wifiDevice
            onToggled: Sys.setWifi(!Sys.wifiEnabled)
            onMoreClicked: root.page = "wifi"
          }
          QsTile {
            icon: "bluetooth"
            label: Sys.btConnected.length > 0 ? Sys.btConnected[0].name : tr.t("bluetooth")
            checked: Sys.btEnabled
            more: true
            available: Sys.btAvailable
            onToggled: Sys.setBluetooth(!Sys.btEnabled)
            onMoreClicked: root.page = "bluetooth"
          }
          QsTile {
            icon: "airplane"
            label: tr.t("airplane")
            checked: Sys.airplane
            onToggled: Sys.setAirplane(!Sys.airplane)
          }
          QsTile {
            icon: "weather_sunny_low"
            label: tr.t("nightLight")
            checked: Sys.nightLight
            onToggled: Sys.setNightLight(!Sys.nightLight)
          }
          QsTile {
            icon: "alert_snooze"
            label: tr.t("dnd")
            checked: Sys.dnd
            onToggled: Sys.setDnd(!Sys.dnd)
          }
          QsTile {
            icon: "accessibility"
            label: tr.t("accessibility")
            checked: access.magnifier || !access.animations
            more: true
            onToggled: root.page = "access"
            onMoreClicked: root.page = "access"
          }
        }

        Column {
          id: sliders
          anchors.top: tiles.bottom
          anchors.topMargin: Win.px(4)
          x: root.pad - Win.px(4)
          width: root.cardW - 2 * root.pad + Win.px(8)

          Item {
            width: parent.width
            height: Win.px(48)
            visible: Sys.brightness >= 0
            FluentIcon { id: sun; x: Win.px(8); anchors.verticalCenter: parent.verticalCenter; name: "brightness_high"; size: Win.px(18) }
            Slider {
              anchors.left: sun.right
              anchors.leftMargin: Win.px(12)
              anchors.right: parent.right
              anchors.rightMargin: Win.px(44)
              anchors.verticalCenter: parent.verticalCenter
              value: Sys.brightness
              onMoved: function(v) { Sys.setBrightness(Math.max(0.01, v)) }
            }
          }
          Item {
            width: parent.width
            height: Win.px(48)
            SubtleButton {
              id: speaker
              anchors.verticalCenter: parent.verticalCenter
              width: Win.px(34); height: Win.px(34)
              onClicked: Sys.toggleMute()
              FluentIcon { anchors.centerIn: parent; name: Sys.volumeIcon; size: Win.px(18) }
            }
            Slider {
              id: volume
              anchors.left: speaker.right
              anchors.leftMargin: Win.px(4)
              anchors.right: audioMore.left
              anchors.rightMargin: Win.px(8)
              anchors.verticalCenter: parent.verticalCenter
              value: Sys.muted ? 0 : Sys.volume
              onMoved: function(v) { Sys.setVolume(v) }
            }
            SubtleButton {
              id: audioMore
              anchors.right: parent.right
              anchors.verticalCenter: parent.verticalCenter
              width: Win.px(34); height: Win.px(34)
              onClicked: root.page = "audio"
              FluentIcon { anchors.centerIn: parent; name: "chevron_right"; size: Win.px(12) }
            }
          }
        }
      }

      // ------------------------------------------------------------ wifi
      WifiPage {
        id: wifiPage
        anchors.top: parent.top
        anchors.bottom: footer.top
        width: parent.width
        visible: root.page === "wifi"
        tr: tr
        onBack: root.page = "main"
        onMore: root.settings("network")
      }

      // ------------------------------------------------------- bluetooth
      Item {
        anchors.top: parent.top
        anchors.bottom: footer.top
        width: parent.width
        visible: root.page === "bluetooth"

        PageHeader {
          id: btHeader
          width: parent.width
          title: tr.t("bluetooth")
          showSwitch: Sys.btAvailable
          checked: Sys.btEnabled
          onBack: root.page = "main"
          onToggled: function(on) { Sys.setBluetooth(on) }
        }
        Label {
          visible: !Sys.btEnabled || btList.count === 0
          anchors.centerIn: btList
          text: Sys.btEnabled ? tr.t("noDevices") : tr.t("btIsOff")
          secondary: true
        }
        ListView {
          id: btList
          anchors.top: btHeader.bottom
          anchors.bottom: btMore.top
          x: Win.px(8)
          width: parent.width - Win.px(16)
          clip: true
          visible: Sys.btEnabled
          spacing: Win.px(2)
          model: {
            var list = Bluetooth.devices ? Bluetooth.devices.values.slice() : []
            list = list.filter(function(d) { return d.paired || d.connected || d.name })
            list.sort(function(a, b) {
              if (a.connected !== b.connected) return a.connected ? -1 : 1
              if (a.paired !== b.paired) return a.paired ? -1 : 1
              return String(a.name).localeCompare(String(b.name))
            })
            return list
          }
          delegate: ListRow {
            id: btRow
            required property var modelData
            width: btList.width
            icon: /audio|headset|headphone/.test(modelData.icon || "") ? "headphones" : /input-keyboard/.test(modelData.icon || "") ? "keyboard" : /input-mouse/.test(modelData.icon || "") ? "cursor" : /phone/.test(modelData.icon || "") ? "phone" : "bluetooth"
            iconFilled: modelData.connected
            title: modelData.name || modelData.address
            detail: modelData.connected
              ? (modelData.batteryAvailable ? tr.t("connected") + ", " + tr.t("batteryLevel").arg(Math.round(modelData.battery * 100)) : tr.t("connected"))
              : (modelData.paired ? tr.t("paired") : "")
            onClicked: {
              if (modelData.connected) modelData.disconnect()
              else if (modelData.paired) modelData.connect()
              else { modelData.trusted = true; modelData.pair() }
            }
          }
        }
        MoreLink {
          id: btMore
          anchors.bottom: parent.bottom
          text: tr.t("moreBluetooth")
          onClicked: root.settings("bluetooth")
        }
      }

      // ----------------------------------------------------------- audio
      Item {
        anchors.top: parent.top
        anchors.bottom: footer.top
        width: parent.width
        visible: root.page === "audio"

        PageHeader { id: audioHeader; width: parent.width; title: tr.t("sound"); onBack: root.page = "main" }
        ListView {
          id: sinkList
          anchors.top: audioHeader.bottom
          anchors.bottom: audioMore2.top
          x: Win.px(8)
          width: parent.width - Win.px(16)
          clip: true
          spacing: Win.px(2)
          model: Sys.sinks
          delegate: ListRow {
            required property var modelData
            width: sinkList.width
            readonly property bool current: Sys.sink && modelData.id === Sys.sink.id
            icon: /headphone|headset/i.test(Sys.sinkName(modelData)) ? "headphones" : "speaker_2"
            iconFilled: current
            title: Sys.sinkName(modelData)
            checked: current
            onClicked: Sys.setSink(modelData)
          }
        }
        MoreLink {
          id: audioMore2
          anchors.bottom: parent.bottom
          text: tr.t("moreSound")
          onClicked: root.settings("system")
        }
      }

      // ---------------------------------------------------- accessibility
      Item {
        anchors.top: parent.top
        anchors.bottom: footer.top
        width: parent.width
        visible: root.page === "access"

        PageHeader { id: accHeader; width: parent.width; title: tr.t("accessibility"); onBack: root.page = "main" }
        Column {
          anchors.top: accHeader.bottom
          x: Win.px(8)
          width: parent.width - Win.px(16)
          spacing: Win.px(2)
          Repeater {
            model: [
              { key: "magnifier", icon: "zoom_in", title: tr.t("magnifier"), detail: tr.t("magnifierHint") },
              { key: "animations", icon: "sparkle", title: tr.t("reduceMotion"), detail: tr.t("reduceMotionHint") }
            ]
            delegate: ListRow {
              id: accRow
              required property var modelData
              width: parent.width
              icon: modelData.icon
              title: modelData.title
              detail: modelData.detail
              readonly property bool on: modelData.key === "magnifier" ? access.magnifier : access.animations
              onClicked: sw.toggled(!on)
              ToggleSwitch {
                id: sw
                anchors.right: parent.right
                anchors.rightMargin: Win.px(12)
                anchors.verticalCenter: parent.verticalCenter
                checked: accRow.on
                onToggled: function(v) {
                  if (accRow.modelData.key === "magnifier") access.setMagnifier(v)
                  else access.setAnimations(v)
                }
              }
            }
          }
          ListRow {
            width: parent.width
            icon: "text_font_size"
            title: tr.t("textSize")
            detail: tr.t("textSizeHint")
            onClicked: root.settings("accessibility")
          }
        }
      }

      // ---------------------------------------------------------- footer
      Rectangle {
        id: footer
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: root.footerH
        color: Win.flyoutFooter
        bottomLeftRadius: Win.radiusOverlay
        bottomRightRadius: Win.radiusOverlay
        Divider { anchors.top: parent.top; anchors.left: parent.left; anchors.right: parent.right }

        SubtleButton {
          id: batteryButton
          x: Win.px(12)
          anchors.verticalCenter: parent.verticalCenter
          height: Win.px(36)
          width: batteryRow.implicitWidth + Win.px(16)
          onClicked: root.settings("system")
          Row {
            id: batteryRow
            anchors.centerIn: parent
            spacing: Win.px(8)
            FluentIcon { anchors.verticalCenter: parent.verticalCenter; name: Sys.hasBattery ? Sys.batteryIcon : "plug_connected"; size: Win.px(18) }
            Label {
              anchors.verticalCenter: parent.verticalCenter
              text: !Sys.hasBattery ? tr.t("noBattery")
                : Sys.charging ? tr.t("batteryCharging").arg(Sys.batteryPercent) : tr.t("battery").arg(Sys.batteryPercent)
              font.pixelSize: Win.caption
            }
          }
        }
        SubtleButton {
          anchors.right: parent.right
          anchors.rightMargin: Win.px(12)
          anchors.verticalCenter: parent.verticalCenter
          width: Win.px(36); height: Win.px(36)
          onClicked: root.settings("system")
          FluentIcon { anchors.centerIn: parent; name: "settings"; size: Win.px(18) }
        }
      }
    }
  }
}
