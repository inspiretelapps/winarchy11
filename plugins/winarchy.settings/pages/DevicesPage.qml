import QtQuick
import Quickshell
import Quickshell.Bluetooth
import "../../winarchy-common"
import ".."

Column {
  id: page
  property var settings: null
  property var tr: null
  width: parent ? parent.width : 0
  spacing: Win.px(4)

  SettingCard {
    icon: "bluetooth"
    title: page.tr.t("Bluetooth")
    description: !Sys.btAvailable ? page.tr.t("No Bluetooth adapter found") : Sys.btEnabled ? page.tr.t("Discoverable as \"%1\"").arg(Sys.btAdapter.name) : page.tr.t("Off")
    ToggleSwitch { visible: Sys.btAvailable; anchors.verticalCenter: parent.verticalCenter; checked: Sys.btEnabled; onToggled: function(on) { Sys.setBluetooth(on) } }
  }
  SettingCard {
    visible: Sys.btEnabled
    icon: "add"
    title: page.tr.t("Add device")
    description: page.tr.t("Pair a mouse, keyboard, headphones or other device")
    Button { anchors.verticalCenter: parent.verticalCenter; text: page.tr.t("Add device"); accent: true; onClicked: page.settings.openPanel("winarchy.quicksettings", { page: "bluetooth" }) }
  }

  SectionTitle { visible: devices.count > 0; text: page.tr.t("Devices") }
  Repeater {
    id: devices
    model: {
      var list = Bluetooth.devices ? Bluetooth.devices.values.slice() : []
      return list.filter(function(d) { return d.paired }).sort(function(a, b) { return String(a.name).localeCompare(String(b.name)) })
    }
    delegate: SettingCard {
      required property var modelData
      required property int index
      icon: /audio|headset|headphone/.test(modelData.icon || "") ? "headphones" : /keyboard/.test(modelData.icon || "") ? "keyboard" : /mouse/.test(modelData.icon || "") ? "cursor" : /phone/.test(modelData.icon || "") ? "phone" : "bluetooth"
      title: modelData.name || modelData.address
      description: modelData.connected ? (modelData.batteryAvailable ? page.tr.t("Connected · %1% battery").arg(Math.round(modelData.battery * 100)) : page.tr.t("Connected")) : page.tr.t("Paired")
      first: index === 0
      last: index === devices.count - 1
      Button {
        anchors.verticalCenter: parent.verticalCenter
        text: modelData.connected ? page.tr.t("Disconnect") : page.tr.t("Connect")
        onClicked: modelData.connected ? modelData.disconnect() : modelData.connect()
      }
      Button { anchors.verticalCenter: parent.verticalCenter; text: page.tr.t("Remove"); onClicked: modelData.forget() }
    }
  }

  SectionTitle { text: page.tr.t("Input") }
  SettingCard {
    icon: "keyboard"
    title: page.tr.t("Keyboard layouts")
    description: kb.text
    last: false
    Button { anchors.verticalCenter: parent.verticalCenter; text: page.tr.t("Change"); onClicked: page.settings.inTerminal("omarchy-setup-keyboard") }
  }
  Probe { id: kb; command: ["sh", "-c", "hyprctl devices -j | jq -r '[.keyboards[] | select(.main) | .layout][0] // empty'"] }
  SettingCard {
    icon: "cursor"
    title: page.tr.t("Touchpad")
    description: page.tr.t("Turn the touchpad off when a mouse is enough, or back on")
    first: false
    Button { anchors.verticalCenter: parent.verticalCenter; text: page.tr.t("Turn on"); onClicked: page.settings.run(["omarchy-device-touchpad", "on"]) }
    Button { anchors.verticalCenter: parent.verticalCenter; text: page.tr.t("Turn off"); onClicked: page.settings.run(["omarchy-device-touchpad", "off"]) }
  }
}
