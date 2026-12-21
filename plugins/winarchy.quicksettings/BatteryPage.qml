import QtQuick
import "../winarchy-common"

// The Battery & power page inside Quick Settings: live percentage, current
// wattage draw/charge, selectable power modes, and a toggle to show the
// battery percentage next to the taskbar icon.
Item {
  id: page
  property var tr: null
  signal back()
  signal more()

  readonly property var profileDefs: [
    { value: "power-saver", icon: "battery_saver", title: page.tr.t("profileSaver"), detail: page.tr.t("profileSaverHint") },
    { value: "balanced", icon: "gauge", title: page.tr.t("profileBalanced"), detail: page.tr.t("profileBalancedHint") },
    { value: "performance", icon: "flash", title: page.tr.t("profilePerformance"), detail: page.tr.t("profilePerformanceHint") }
  ]
  readonly property var availableProfiles: {
    var list = Sys.powerProfiles || []
    if (list.length === 0) return page.profileDefs
    return page.profileDefs.filter(function(p) { return list.indexOf(p.value) >= 0 })
  }
  readonly property bool holdingCharge: Sys.batteryLimitState === "on" && !Sys.discharging && Sys.batteryStateText !== "charging" && Sys.batteryWattsValue <= 0.2
  readonly property string statusLine: {
    if (!Sys.hasBattery) return page.tr.t("noBattery")
    if (page.holdingCharge) return Sys.batteryThresholdText ? page.tr.t("holdingAt").arg(Sys.batteryThresholdText) : page.tr.t("pluggedIn")
    if (Sys.batteryStateText === "fully-charged") return page.tr.t("fullyCharged")
    var t = Sys.batteryTimeText || Sys.batteryTime
    if (Sys.charging && Sys.batteryStateText === "charging") return t ? page.tr.t("chargingTime").arg(t) : page.tr.t("charging")
    if (!Sys.discharging) return page.tr.t("pluggedIn")
    return t ? page.tr.t("remainingTime").arg(t) : page.tr.t("onBattery")
  }
  readonly property string wattsLabel: {
    if (page.holdingCharge || Sys.batteryStateText === "fully-charged") return page.tr.t("idle")
    if (Sys.charging && !Sys.discharging) return page.tr.t("chargingRate")
    return page.tr.t("drawingRate")
  }
  readonly property bool activeCharging: Sys.charging && !Sys.discharging && !page.holdingCharge && Sys.batteryStateText !== "fully-charged"
  readonly property color barColor: {
    if (page.activeCharging) return Win.success
    if (Sys.batteryPercent <= 15) return Win.danger
    return Win.accent
  }
  readonly property real desiredHeight: header.height + body.implicitHeight + Win.px(12) + moreLink.height

  PageHeader {
    id: header
    width: parent.width
    title: page.tr.t("batteryTitle")
    onBack: page.back()
  }

  Column {
    id: body
    anchors.top: header.bottom
    anchors.topMargin: Win.px(4)
    x: Win.px(16)
    width: parent.width - Win.px(32)
    spacing: Win.px(10)

    // Summary card: percentage, status, live wattage, and level bar.
    Rectangle {
      width: parent.width
      height: Win.px(88)
      radius: Win.radiusControl + 2
      color: Win.card
      border.width: 1
      border.color: Win.strokeCard

      Item {
        id: heroRow
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.leftMargin: Win.px(14)
        anchors.rightMargin: Win.px(14)
        anchors.topMargin: Win.px(14)
        height: Win.px(44)

        FluentIcon {
          id: heroIcon
          anchors.left: parent.left
          anchors.verticalCenter: parent.verticalCenter
          name: Sys.batteryIcon
          size: Win.px(30)
          color: page.barColor
        }

        Column {
          anchors.left: heroIcon.right
          anchors.leftMargin: Win.px(12)
          anchors.right: wattsBox.left
          anchors.rightMargin: Win.px(8)
          anchors.verticalCenter: parent.verticalCenter
          spacing: Win.px(1)

          Label {
            width: parent.width
            text: Sys.hasBattery ? Sys.batteryPercent + "%" : page.tr.t("noBattery")
            font.pixelSize: Win.subtitle
            strong: true
          }
          Label {
            width: parent.width
            text: page.statusLine
            secondary: true
            font.pixelSize: Win.caption
          }
        }

        Column {
          id: wattsBox
          anchors.right: parent.right
          anchors.verticalCenter: parent.verticalCenter
          visible: Sys.hasBattery && (Sys.batteryWatts !== "" || page.holdingCharge || Sys.batteryStateText === "fully-charged")
          spacing: Win.px(1)

          Label {
            anchors.right: parent.right
            text: Sys.batteryWatts !== "" ? Sys.batteryWatts : "0W"
            font.pixelSize: Win.body + 1
            strong: true
            color: page.activeCharging ? Win.success : Win.text
          }
          Label {
            anchors.right: parent.right
            text: page.wattsLabel
            secondary: true
            font.pixelSize: Win.px(11)
          }
        }
      }

      Rectangle {
        id: track
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.leftMargin: Win.px(14)
        anchors.rightMargin: Win.px(14)
        anchors.bottomMargin: Win.px(14)
        height: Win.px(6)
        radius: height / 2
        visible: Sys.hasBattery
        color: Win.dark ? Qt.rgba(1, 1, 1, 0.14) : Qt.rgba(0, 0, 0, 0.10)

        Rectangle {
          height: parent.height
          radius: parent.radius
          color: page.barColor
          width: Math.max(height, parent.width * Math.max(0, Math.min(1, Sys.batteryPercent / 100)))
          Behavior on width { NumberAnimation { duration: Win.duration(220); easing.type: Easing.OutCubic } }
        }
      }
    }

    // Power modes
    Column {
      width: parent.width
      spacing: Win.px(2)

      Label {
        leftPadding: Win.px(4)
        bottomPadding: Win.px(4)
        text: page.tr.t("powerModeTitle")
        font.pixelSize: Win.caption
        strong: true
        secondary: true
      }

      Repeater {
        model: page.availableProfiles
        delegate: SubtleButton {
          id: modeRow
          required property var modelData
          readonly property bool active: Sys.activePowerProfile === modelData.value
          width: parent.width
          height: Win.px(46)
          checked: active
          onClicked: Sys.setPowerProfile(modelData.value)

          Rectangle {
            visible: modeRow.active
            x: 0
            anchors.verticalCenter: parent.verticalCenter
            width: Win.px(3)
            height: Win.px(18)
            radius: Win.px(2)
            color: Win.accent
          }
          FluentIcon {
            id: modeIcon
            x: Win.px(12)
            anchors.verticalCenter: parent.verticalCenter
            name: modeRow.modelData.icon
            filled: modeRow.active
            size: Win.px(18)
            color: modeRow.active ? Win.accent : Win.text
          }
          Column {
            anchors.left: modeIcon.right
            anchors.leftMargin: Win.px(12)
            anchors.right: modeCheck.left
            anchors.rightMargin: Win.px(8)
            anchors.verticalCenter: parent.verticalCenter
            spacing: Win.px(1)
            Label { width: parent.width; text: modeRow.modelData.title; strong: modeRow.active }
            Label { width: parent.width; text: modeRow.modelData.detail; secondary: true; font.pixelSize: Win.px(11) }
          }
          FluentIcon {
            id: modeCheck
            anchors.right: parent.right
            anchors.rightMargin: Win.px(12)
            anchors.verticalCenter: parent.verticalCenter
            name: "checkmark"
            size: Win.px(14)
            color: Win.accent
            visible: modeRow.active
          }
        }
      }
    }

    Divider { width: parent.width; visible: Sys.hasBattery }

    // Show battery percentage next to the taskbar icon
    SubtleButton {
      id: percentRow
      visible: Sys.hasBattery
      width: parent.width
      height: Win.px(44)
      onClicked: percentSwitch.toggled(!percentSwitch.checked)

      FluentIcon {
        id: percentIcon
        x: Win.px(12)
        anchors.verticalCenter: parent.verticalCenter
        name: Sys.batteryIcon
        size: Win.px(18)
      }
      Label {
        anchors.left: percentIcon.right
        anchors.leftMargin: Win.px(12)
        anchors.right: percentSwitch.left
        anchors.rightMargin: Win.px(8)
        anchors.verticalCenter: parent.verticalCenter
        text: page.tr.t("showBatteryPercent")
      }
      ToggleSwitch {
        id: percentSwitch
        anchors.right: parent.right
        anchors.rightMargin: Win.px(12)
        anchors.verticalCenter: parent.verticalCenter
        checked: Prefs.get("showBatteryPercent") === true
        onToggled: function(on) { Prefs.set("showBatteryPercent", on) }
      }
    }
  }

  MoreLink {
    id: moreLink
    anchors.bottom: parent.bottom
    text: page.tr.t("morePower")
    onClicked: page.more()
  }
}
