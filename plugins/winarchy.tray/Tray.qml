import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "../winarchy-common"

// The right end of a Windows 11 taskbar: the hidden-icons chevron, the
// network / volume / battery group that opens Quick Settings, the clock and
// date that open the notification centre (with an unread badge), and the
// Show Desktop sliver at the very edge.
BarWidget {
  id: root
  moduleName: "winarchy.tray"
  implicitWidth: row.implicitWidth
  implicitHeight: barSize

  BarLock { widget: root }

  // A taskbar as low as a camera notch has room for one line of text.
  readonly property real slot: Math.min(Win.px(40), barSize - 2)
  readonly property bool compact: slot < Win.px(36)

  Translations { id: tr; directory: Qt.resolvedUrl("i18n") }

  readonly property bool overflowOnBar: {
    var layout = (root.bar && root.bar.layoutConfig) || {}
    for (var region in layout)
      if (Array.isArray(layout[region]) && layout[region].some(function(w) { return w && w.id === "winarchy.overflow" })) return true
    return false
  }
  readonly property bool showBell: Prefs.get("showBell") !== false
  readonly property bool showBatteryPercent: Prefs.get("showBatteryPercent") === true
  readonly property bool showStayAwake: Prefs.get("showStayAwake") !== false
  readonly property var idleService: root.shellRef && typeof root.shellRef.firstPartyServiceFor === "function"
    ? root.shellRef.firstPartyServiceFor("omarchy.idle") : null
  property bool stayAwakeLocal: false
  readonly property bool stayAwake: idleService ? idleService.stayAwake : stayAwakeLocal
  Component.onCompleted: {
    Sys.refreshBattery()
    stayAwakeProbe.running = true
  }

  function refreshStayAwake() {
    if (!root.idleService && !stayAwakeProbe.running && !stayAwakeToggleProc.running)
      stayAwakeProbe.running = true
  }
  function toggleStayAwake() {
    if (root.idleService) {
      root.idleService.setIdleEnabled(root.stayAwake)
      return
    }
    var target = !root.stayAwakeLocal
    root.stayAwakeLocal = target
    stayAwakeToggleProc.command = ["omarchy-toggle-idle", target ? "stay-awake" : "allow-idle"]
    stayAwakeToggleProc.running = true
  }

  FileView {
    id: stayAwakeDirWatcher
    path: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/omarchy/indicators"
    watchChanges: true
    printErrors: false
    onFileChanged: root.refreshStayAwake()
  }
  Process {
    id: stayAwakeProbe
    command: ["omarchy-toggle-idle", "status"]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        try {
          var parsed = JSON.parse(String(text).trim())
          if (parsed && typeof parsed.enabled === "boolean") root.stayAwakeLocal = parsed.enabled
        } catch (e) {}
      }
    }
  }
  Process {
    id: stayAwakeToggleProc
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        var out = String(text).trim()
        if (out === "disabled") root.stayAwakeLocal = true
        else if (out === "enabled") root.stayAwakeLocal = false
      }
    }
  }

  readonly property var shellRef: root.bar ? root.bar.shell : null

  function toggleOverlay(id, payload) {
    var json = JSON.stringify(payload || {})
    var shell = root.shellRef
    if (shell && typeof shell.toggle === "function" && shell.toggle(id, json)) return
    root.bar.run("omarchy-shell shell toggle " + Util.shellQuote(id) + " " + Util.shellQuote(json))
  }

  // The clock ticks on the minute.
  property date now: new Date()
  Timer {
    interval: 1000 * (60 - new Date().getSeconds()) + 50
    running: true
    repeat: true
    onTriggered: { root.now = new Date(); interval = 60000 }
  }
  readonly property var locale: Qt.locale(Commons.I18n.formatLocale)

  Row {
    id: row
    anchors.verticalCenter: parent.verticalCenter
    spacing: Win.px(2)

    // Hidden icons, unless winarchy.overflow shows them further along the bar.
    Loader {
      active: !root.overflowOnBar
      visible: !!item && item.hasIcons
      anchors.verticalCenter: parent.verticalCenter
      sourceComponent: HiddenIcons { bar: root.bar }
    }

    // Stay awake toggle (mirrors Omarchy's coffee-mug idle indicator).
    SubtleButton {
      id: stayAwakeBtn
      visible: root.showStayAwake
      height: root.slot
      width: Win.px(36)
      anchors.verticalCenter: parent.verticalCenter
      acceptedButtons: Qt.LeftButton | Qt.RightButton
      onClicked: function(m) {
        if (m.button === Qt.RightButton) root.openStayAwakeMenu()
        else root.toggleStayAwake()
      }
      onHoveredChanged: {
        if (hovered) root.refreshStayAwake()
        if (!root.bar) return
        if (hovered) root.bar.showTooltip(stayAwakeBtn, root.stayAwake ? tr.t("allowIdleLock") : tr.t("stayAwake"))
        else root.bar.hideTooltip(stayAwakeBtn)
      }
      Text {
        anchors.centerIn: parent
        textFormat: Text.PlainText
        text: ""
        font.family: root.bar ? root.bar.fontFamily : Style.font.family
        font.pixelSize: Win.px(18)
        color: root.stayAwake ? Win.text : (stayAwakeBtn.hovered ? Win.textSecondary : Qt.rgba(Win.text.r, Win.text.g, Win.text.b, 0.42))
        verticalAlignment: Text.AlignVCenter
        horizontalAlignment: Text.AlignHCenter
      }
    }

    // Network, volume, battery: each icon is sized to match Wi-Fi visually
    // and vertically centered to the pixel. Wi-Fi opens full Quick Settings,
    // speaker opens Sound directly, and battery opens Power & battery.
    Row {
      anchors.verticalCenter: parent.verticalCenter
      spacing: 0

      SubtleButton {
        id: wifiBtn
        height: root.slot
        width: Win.px(34)
        anchors.verticalCenter: parent.verticalCenter
        acceptedButtons: Qt.LeftButton
        onClicked: root.toggleOverlay("winarchy.quicksettings", {})
        onHoveredChanged: {
          if (!root.bar) return
          if (hovered) root.bar.showTooltip(wifiBtn, root.wifiTooltip())
          else root.bar.hideTooltip(wifiBtn)
        }
        FluentIcon {
          anchors.centerIn: parent
          name: Sys.networkIcon
          size: Win.px(Sys.networkIcon.indexOf("wifi") === 0 ? 20 : 18)
        }
      }

      SubtleButton {
        id: volumeBtn
        height: root.slot
        width: Win.px(34)
        anchors.verticalCenter: parent.verticalCenter
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton
        onClicked: function(m) {
          if (m.button === Qt.MiddleButton) Sys.toggleMute()
          else root.toggleOverlay("winarchy.quicksettings", { page: "audio" })
        }
        onHoveredChanged: {
          if (!root.bar) return
          if (hovered) root.bar.showTooltip(volumeBtn, root.volumeTooltip())
          else root.bar.hideTooltip(volumeBtn)
        }
        WheelHandler {
          onWheel: function(e) { Sys.setVolume(Sys.volume + (e.angleDelta.y > 0 ? 0.02 : -0.02)) }
        }
        FluentIcon {
          anchors.centerIn: parent
          anchors.verticalCenterOffset: Win.px(1)
          name: Sys.volumeIcon
          size: Win.px(19)
        }
      }

      SubtleButton {
        id: batteryBtn
        visible: Sys.hasBattery
        height: root.slot
        width: Math.max(Win.px(38), batteryTrayCol.implicitWidth + Win.px(12))
        anchors.verticalCenter: parent.verticalCenter
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: function(m) {
          if (m.button === Qt.RightButton) root.openBatteryMenu()
          else root.toggleOverlay("winarchy.quicksettings", { page: "battery" })
        }
        onHoveredChanged: {
          if (!root.bar) return
          if (hovered) root.bar.showTooltip(batteryBtn, root.batteryTooltip())
          else root.bar.hideTooltip(batteryBtn)
        }
        Column {
          id: batteryTrayCol
          anchors.centerIn: parent
          anchors.verticalCenterOffset: root.showBatteryPercent ? Win.px(1) : Win.px(2)
          spacing: Win.px(1)
          BatteryIcon {
            anchors.horizontalCenter: parent.horizontalCenter
            width: Win.px(22)
            height: Win.px(11)
            level: Sys.batteryPercent
            charging: Sys.charging && !Sys.discharging
            holding: Sys.batteryLimitState === "on" && !Sys.discharging && Sys.batteryStateText !== "charging" && Sys.batteryWattsValue <= 0.2
            full: Sys.batteryStateText === "fully-charged"
          }
          Label {
            visible: root.showBatteryPercent
            anchors.horizontalCenter: parent.horizontalCenter
            text: Sys.batteryPercent + "%"
            font.pixelSize: Win.px(9)
            topPadding: 0
            bottomPadding: 0
            lineHeight: 0.9
            color: (Sys.batteryPercent <= 15 && Sys.discharging) ? Win.danger : Win.textSecondary
            strong: true
          }
        }
      }
    }

    // Clock, date and notifications.
    SubtleButton {
      id: clock
      height: root.slot
      width: clockRow.implicitWidth + Win.px(20)
      anchors.verticalCenter: parent.verticalCenter
      acceptedButtons: Qt.LeftButton | Qt.RightButton
      onClicked: function(m) {
        if (m.button === Qt.RightButton) root.openClockMenu()
        else root.toggleOverlay("winarchy.notifcenter", {})
      }
      onHoveredChanged: {
        if (!root.bar) return
        if (hovered) root.bar.showTooltip(clock, root.now.toLocaleDateString(root.locale, Locale.LongFormat))
        else root.bar.hideTooltip(clock)
      }
      Row {
        id: clockRow
        anchors.centerIn: parent
        spacing: Win.px(10)
        // Time over date; on one line, the date and then the time.
        Grid {
          anchors.verticalCenter: parent.verticalCenter
          columns: root.compact ? 2 : 1
          columnSpacing: Win.px(8)
          layoutDirection: root.compact ? Qt.RightToLeft : Qt.LeftToRight
          horizontalItemAlignment: Grid.AlignRight
          Label {
            text: Win.formatTime(root.now)
            font.pixelSize: Win.caption
          }
          Label {
            text: Win.formatDate(root.now)
            font.pixelSize: Win.caption
          }
        }
        // The bell, with the unread count.
        Item {
          visible: root.showBell
          width: Win.px(18)
          height: Win.px(18)
          anchors.verticalCenter: parent.verticalCenter
          FluentIcon {
            anchors.centerIn: parent
            name: Sys.dnd ? "alert_snooze" : "alert"
            size: Win.px(16)
            visible: Notes.unread === 0
          }
          Rectangle {
            visible: Notes.unread > 0
            anchors.centerIn: parent
            width: Math.max(Win.px(18), badge.implicitWidth + Win.px(8))
            height: Win.px(18)
            radius: height / 2
            color: Win.accent
            Label {
              id: badge
              anchors.centerIn: parent
              text: Notes.unread > 99 ? "99+" : String(Notes.unread)
              color: Win.onAccent
              font.pixelSize: Win.px(11)
              strong: true
            }
          }
        }
      }
    }

    // Show Desktop: the thin strip at the edge.
    Item {
      width: Win.px(12)
      height: root.barSize
      property alias mouseArea: peek
      signal clicked(var mouse)
      onClicked: root.bar.run("winarchy show-desktop")
      MouseArea {
        id: peek
        anchors.fill: parent
        hoverEnabled: true
        onContainsMouseChanged: {
          if (!root.bar) return
          if (containsMouse) root.bar.showTooltip(peek, tr.t("showDesktop"))
          else root.bar.hideTooltip(peek)
        }
      }
      Rectangle {
        anchors.right: parent.right
        anchors.rightMargin: Win.px(4)
        anchors.verticalCenter: parent.verticalCenter
        width: 1
        height: Win.px(16)
        color: Win.textTertiary
        opacity: peek.containsMouse ? 1 : 0
      }
    }
  }

  ContextMenu { id: clockMenu; onTaskbar: true; menuWidth: Win.px(240) }
  ContextMenu { id: batteryMenu; onTaskbar: true; menuWidth: Win.px(250) }
  ContextMenu { id: stayAwakeMenu; onTaskbar: true; menuWidth: Win.px(230) }

  function openStayAwakeMenu() {
    if (root.bar) root.bar.hideTooltip(stayAwakeBtn)
    stayAwakeMenu.popup(stayAwakeBtn, stayAwakeBtn.width - stayAwakeMenu.menuWidth, 0, [
      { text: tr.t(root.stayAwake ? "allowIdleLock" : "stayAwake"), icon: root.stayAwake ? "sleep" : "timer", action: function() { root.toggleStayAwake() } },
      { separator: true },
      { text: tr.t("hideStayAwake"), icon: "eye_off", action: function() { Prefs.set("showStayAwake", false) } }
    ])
  }

  function openBatteryMenu() {
    if (root.bar) root.bar.hideTooltip(batteryBtn)
    batteryMenu.popup(batteryBtn, batteryBtn.width - batteryMenu.menuWidth, 0, [
      { text: tr.t(root.showBatteryPercent ? "hideBatteryPercent" : "showBatteryPercent"), icon: "battery_charge", action: function() { Prefs.set("showBatteryPercent", !root.showBatteryPercent) } },
      { separator: true },
      { text: tr.t("powerSettings"), icon: "settings", action: function() { root.toggleOverlay("winarchy.settings", { page: "system", section: "power" }) } }
    ])
  }

  function openClockMenu() {
    if (root.bar) root.bar.hideTooltip(clock)
    clockMenu.popup(clock, clock.width - clockMenu.menuWidth, 0, [
      { text: tr.t(Sys.dnd ? "dndOff" : "dndOn"), icon: Sys.dnd ? "alert" : "alert_snooze", action: function() { Sys.setDnd(!Sys.dnd) } },
      { text: tr.t(root.showBell ? "hideBell" : "showBell"), icon: root.showBell ? "alert_off" : "alert", action: function() { Prefs.set("showBell", !root.showBell) } },
      { separator: true },
      { text: tr.t("notificationSettings"), icon: "settings", action: function() { root.toggleOverlay("winarchy.settings", { page: "system", section: "notifications" }) } },
      { text: tr.t("adjustTime"), icon: "clock", action: function() { root.toggleOverlay("winarchy.settings", { page: "time" }) } }
    ])
  }

  function profileLabel(id) {
    if (id === "power-saver") return tr.t("profileSaver")
    if (id === "performance") return tr.t("profilePerformance")
    if (id === "balanced") return tr.t("profileBalanced")
    return ""
  }

  function batteryTooltip() {
    var lines = []
    lines.push((Sys.charging ? tr.t("batteryCharging") : tr.t("battery")).arg(Sys.batteryPercent))
    if (Sys.batteryWatts !== "") lines.push(tr.t("powerUsage").arg(Sys.batteryWatts))
    var mode = root.profileLabel(Sys.activePowerProfile)
    if (mode !== "") lines.push(tr.t("powerMode").arg(mode))
    return lines.join("\n")
  }

  function wifiTooltip() {
    return Sys.online ? tr.t("network").arg(Sys.networkName) : tr.t("noNetwork")
  }

  function volumeTooltip() {
    return Sys.muted ? tr.t("muted") : tr.t("volume").arg(Math.round(Sys.volume * 100))
  }
}
