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

  // ------------------------------------------------------------ display
  SectionTitle { text: page.tr ? page.tr.t("Display") : "" }
  SettingCard {
    icon: "brightness_high"
    title: page.tr.t("Brightness")
    description: page.tr.t("Adjust the brightness of the built-in display")
    visible: Sys.brightness >= 0
    last: false
    Slider { width: Win.px(220); anchors.verticalCenter: parent.verticalCenter; value: Sys.brightness; onMoved: function(v) { Sys.setBrightness(Math.max(0.01, v)) } }
  }
  SettingCard {
    icon: "weather_sunny_low"
    title: page.tr.t("Night light")
    description: page.tr.t("Use warmer colours to help block blue light")
    first: false
    last: false
    ToggleSwitch { anchors.verticalCenter: parent.verticalCenter; checked: Sys.nightLight; onToggled: function(on) { Sys.setNightLight(on) } }
  }
  SettingCard {
    icon: "desktop"
    title: page.tr.t("Scale")
    description: monitors.name ? page.tr.t("Size of text, apps and other items on %1").arg(monitors.name) : ""
    first: false
    ChoiceButton {
      anchors.verticalCenter: parent.verticalCenter
      value: monitors.scale
      options: [1, 1.25, 1.5, 1.6, 1.75, 2, 2.5, 3].map(function(s) { return { text: Math.round(s * 100) + "%", value: s } })
      onChosen: function(v) {
        page.settings.run(["omarchy-hyprland-monitor-scaling", "--monitor", monitors.name, String(v)])
        rescan.restart()
      }
    }
  }
  Probe {
    id: monitors
    command: ["hyprctl", "monitors", "-j"]
    property string name: ""
    property real scale: 1
    onDone: function(t) {
      try {
        var list = JSON.parse(t)
        var m = list.filter(function(x) { return x.focused })[0] || list[0]
        name = m.name; scale = Math.round(m.scale * 100) / 100
      } catch (e) {}
    }
  }
  Timer { id: rescan; interval: 1500; onTriggered: monitors.refresh() }

  // -------------------------------------------------------------- sound
  SectionTitle { text: page.tr.t("Sound") }
  SettingCard {
    icon: "speaker_2"
    title: page.tr.t("Output")
    description: page.tr.t("Choose where to play sound")
    last: false
    ChoiceButton {
      anchors.verticalCenter: parent.verticalCenter
      value: Sys.sink ? Sys.sink.id : null
      options: Sys.sinks.map(function(n) { return { text: Sys.sinkName(n), value: n.id } })
      onChosen: function(id) { var s = Sys.sinks.filter(function(n) { return n.id === id })[0]; if (s) Sys.setSink(s) }
    }
  }
  SettingCard {
    icon: Sys.volumeIcon
    title: page.tr.t("Volume")
    first: false
    Slider { width: Win.px(220); anchors.verticalCenter: parent.verticalCenter; value: Sys.muted ? 0 : Sys.volume; onMoved: function(v) { Sys.setVolume(v) } }
  }

  // ------------------------------------------------------ notifications
  SectionTitle { text: page.tr.t("Notifications") }
  SettingCard {
    icon: "alert_snooze"
    title: page.tr.t("Do not disturb")
    description: page.tr.t("Notifications are kept in the notification centre without popping up")
    last: false
    ToggleSwitch { anchors.verticalCenter: parent.verticalCenter; checked: Sys.dnd; onToggled: function(on) { Sys.setDnd(on) } }
  }
  SettingCard {
    icon: "alert"
    title: page.tr.t("Notification bell")
    description: page.tr.t("Show the bell and the number of new notifications next to the clock")
    first: false
    ToggleSwitch { anchors.verticalCenter: parent.verticalCenter; checked: Prefs.get("showBell") !== false; onToggled: function(on) { Prefs.set("showBell", on) } }
  }

  // -------------------------------------------------------------- power
  SectionTitle { text: page.tr.t("Power & battery") }
  SettingCard {
    visible: Sys.hasBattery
    icon: Sys.batteryIcon
    title: Sys.batteryPercent + "%"
    description: {
      var parts = []
      parts.push(Sys.charging ? page.tr.t("Charging") : (Sys.batteryTime || page.tr.t("On battery")))
      if (Sys.batteryWatts !== "") parts.push(Sys.batteryWatts)
      return parts.join(" · ")
    }
    last: false
  }
  SettingCard {
    visible: Sys.hasBattery
    icon: "battery_charge"
    title: page.tr.t("Show battery percentage")
    description: page.tr.t("Show the percentage next to the battery icon on the taskbar")
    first: false
    last: false
    ToggleSwitch { anchors.verticalCenter: parent.verticalCenter; checked: Prefs.get("showBatteryPercent") === true; onToggled: function(on) { Prefs.set("showBatteryPercent", on) } }
  }
  SettingCard {
    icon: "timer"
    title: page.tr.t("Stay awake icon")
    description: page.tr.t("Show the stay awake toggle icon on the taskbar")
    first: false
    last: false
    ToggleSwitch { anchors.verticalCenter: parent.verticalCenter; checked: Prefs.get("showStayAwake") !== false; onToggled: function(on) { Prefs.set("showStayAwake", on) } }
  }
  SettingCard {
    icon: "battery_saver"
    title: page.tr.t("Power mode")
    description: page.tr.t("Saved separately for when the computer is plugged in and on battery")
    first: !Sys.hasBattery
    ChoiceButton {
      anchors.verticalCenter: parent.verticalCenter
      value: profile.text
      options: [
        { text: page.tr.t("Best power efficiency"), value: "power-saver" },
        { text: page.tr.t("Balanced"), value: "balanced" },
        { text: page.tr.t("Best performance"), value: "performance" }
      ].filter(function(o) { return profiles.text.indexOf(o.value) >= 0 })
      onChosen: function(v) {
        page.settings.run(["omarchy-powerprofiles-set", Sys.hasBattery && !Sys.charging ? "battery" : "ac", v])
        profileLater.restart()
      }
    }
  }
  Probe { id: profile; command: ["powerprofilesctl", "get"] }
  Probe { id: profiles; command: ["powerprofilesctl", "list"] }
  Timer { id: profileLater; interval: 800; onTriggered: profile.refresh() }

  // ------------------------------------------------------------ storage
  SectionTitle { text: page.tr.t("Storage") }
  SettingCard {
    icon: "storage"
    title: page.tr.t("Local disk (/)")
    description: disk.used ? page.tr.t("%1 used of %2").arg(disk.used).arg(disk.size) : ""
    Rectangle {
      anchors.verticalCenter: parent.verticalCenter
      width: Win.px(200); height: Win.px(6); radius: 3
      color: Win.dark ? Qt.rgba(1, 1, 1, 0.15) : Qt.rgba(0, 0, 0, 0.12)
      Rectangle { width: parent.width * disk.fraction; height: parent.height; radius: 3; color: Win.accent }
    }
  }
  Probe {
    id: disk
    command: ["df", "-h", "--output=used,size,pcent", "/"]
    property string used: ""
    property string size: ""
    property real fraction: 0
    onDone: function(t) {
      var parts = t.split("\n").pop().trim().split(/\s+/)
      used = parts[0] || ""; size = parts[1] || ""; fraction = (parseInt(parts[2]) || 0) / 100
    }
  }

  // -------------------------------------------------------------- about
  SectionTitle { text: page.tr.t("About") }
  SettingCard {
    icon: "laptop"
    title: about.host || page.tr.t("This computer")
    description: about.summary
    Button { anchors.verticalCenter: parent.verticalCenter; text: page.tr.t("Copy"); onClicked: page.settings.run(["wl-copy", "--", about.host + "\n" + about.summary]) }
    Button { anchors.verticalCenter: parent.verticalCenter; text: page.tr.t("Rename this PC"); onClicked: page.settings.inTerminal("omarchy-setup-hostname") }
  }
  Probe {
    id: about
    command: ["sh", "-c", "hostnamectl hostname 2>/dev/null || cat /etc/hostname; echo \"Omarchy $(omarchy-version 2>/dev/null | cut -d. -f1-3)\"; lscpu | sed -n 's/^Model name: *//p' | head -1; free -h | awk '/^Mem:/{print $2\" memory\"}'; echo \"Linux $(uname -r)\""]
    property string host: ""
    property string summary: ""
    onDone: function(t) { var l = t.split("\n"); host = l[0] || ""; summary = l.slice(1).filter(function(x) { return x }).join(" · ") }
  }
}
