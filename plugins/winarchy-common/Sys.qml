pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Networking
import Quickshell.Bluetooth
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower

// The system state the tray and Quick Settings show, read from the real
// services: NetworkManager (Quickshell.Networking), BlueZ, PipeWire, UPower,
// rfkill, hyprsunset, the display backlight and Omarchy's notification
// service. Everything event-driven where the service offers events; the
// few things only a command can tell are read when Quick Settings opens and
// after each change, never on a timer while nothing looks at them.
QtObject {
  id: sys

  // ------------------------------------------------------------- network
  readonly property var devices: Networking.devices ? Networking.devices.values : []
  function deviceOf(type) {
    for (var i = 0; i < devices.length; i++) if (devices[i].type === type) return devices[i]
    return null
  }
  readonly property var wifiDevice: deviceOf(DeviceType.Wifi)
  readonly property var wiredDevice: deviceOf(DeviceType.Wired)
  readonly property var wifiNetworks: wifiDevice && wifiDevice.networks ? wifiDevice.networks.values : []
  readonly property var connectedWifi: {
    for (var i = 0; i < wifiNetworks.length; i++) if (wifiNetworks[i].connected) return wifiNetworks[i]
    return null
  }
  readonly property bool wifiEnabled: Networking.wifiEnabled
  readonly property bool wiredConnected: !!wiredDevice && wiredDevice.connected
  readonly property bool online: wiredConnected || !!connectedWifi
  readonly property real wifiSignal: connectedWifi ? connectedWifi.signalStrength : 0
  readonly property string networkName: wiredConnected ? "Ethernet" : (connectedWifi ? connectedWifi.name : "")

  readonly property string networkIcon: {
    if (wiredConnected) return "desktop"
    if (!wifiEnabled) return airplane ? "airplane" : "wifi_off"
    if (!connectedWifi) return "wifi_off"
    var s = wifiSignal > 1 ? wifiSignal / 100 : wifiSignal
    if (s > 0.75) return "wifi_1"
    if (s > 0.5) return "wifi_2"
    if (s > 0.25) return "wifi_3"
    return "wifi_4"
  }

  function setWifi(on) {
    Quickshell.execDetached(["omarchy-network-wifi", on ? "on" : "off"])
  }

  // ------------------------------------------------------------ bluetooth
  readonly property var btAdapter: Bluetooth.defaultAdapter
  readonly property bool btAvailable: !!btAdapter
  readonly property bool btEnabled: !!btAdapter && btAdapter.enabled
  readonly property var btConnected: {
    var out = []
    var list = Bluetooth.devices ? Bluetooth.devices.values : []
    for (var i = 0; i < list.length; i++) if (list[i].connected) out.push(list[i])
    return out
  }
  function setBluetooth(on) { if (btAdapter) btAdapter.enabled = on }

  // ---------------------------------------------------------------- audio
  readonly property var sink: Pipewire.defaultAudioSink
  readonly property PwObjectTracker tracker: PwObjectTracker { objects: sys.sink ? [sys.sink] : [] }
  readonly property real volume: sink && sink.audio ? sink.audio.volume : 0
  readonly property bool muted: !!sink && !!sink.audio && sink.audio.muted
  readonly property var sinks: {
    var out = []
    var nodes = Pipewire.nodes ? Pipewire.nodes.values : []
    for (var i = 0; i < nodes.length; i++) {
      var n = nodes[i]
      if (n.isSink && !n.isStream && n.audio) out.push(n)
    }
    return out
  }
  readonly property string volumeIcon: {
    if (!sink) return "speaker_off"
    if (muted || volume <= 0.001) return "speaker_mute"
    if (volume < 0.34) return "speaker_0"
    if (volume < 0.67) return "speaker_1"
    return "speaker_2"
  }
  function setVolume(v) { if (sink && sink.audio) { sink.audio.muted = false; sink.audio.volume = Math.max(0, Math.min(1, v)) } }
  function toggleMute() { if (sink && sink.audio) sink.audio.muted = !sink.audio.muted }
  function setSink(node) { if (node) Pipewire.preferredDefaultAudioSink = node }
  function sinkName(node) {
    if (!node) return ""
    return node.nickname || node.description || node.name || ""
  }

  // -------------------------------------------------------------- battery
  readonly property var battery: UPower.displayDevice
  readonly property bool hasBattery: !!battery && battery.isLaptopBattery
  readonly property real batteryPercent: hasBattery ? Math.round(battery.percentage * (battery.percentage <= 1 ? 100 : 1)) : 0
  readonly property bool charging: hasBattery && (battery.state === UPowerDeviceState.Charging || battery.state === UPowerDeviceState.FullyCharged || battery.state === UPowerDeviceState.PendingCharge)
  readonly property string batteryIcon: {
    if (!hasBattery) return "plug_connected"
    if (charging) return "battery_charge"
    return "battery_" + Math.max(0, Math.min(10, Math.round(batteryPercent / 10)))
  }
  readonly property string batteryTime: {
    if (!hasBattery) return ""
    var secs = charging ? battery.timeToFull : battery.timeToEmpty
    if (!(secs > 0)) return ""
    var h = Math.floor(secs / 3600), m = Math.round((secs % 3600) / 60)
    return h > 0 ? h + " h " + m + " min" : m + " min"
  }
  readonly property bool discharging: hasBattery && (
    batteryStateText !== "" ? batteryStateText === "discharging"
    : battery.state === UPowerDeviceState.Discharging || !!UPower.onBattery
  )
  // Power draw/charge rate (e.g. "6.9W"). Uses omarchy-battery-status when
  // refreshed (reads live sysfs power_now, including signed Apple Silicon
  // readings), falling back to UPower's reactive changeRate.
  property string batteryRateText: ""
  property string batteryStateText: ""
  property string batteryTimeText: ""
  property string batterySizeText: ""
  property string batteryHealthText: ""
  property string batteryLimitState: ""
  property string batteryThresholdText: ""
  readonly property real batteryWattsValue: {
    if (batteryRateText !== "") {
      var parsed = parseFloat(batteryRateText.replace(/[^0-9.,-]/g, "").replace(",", "."))
      if (isFinite(parsed) && parsed >= 0) return parsed
    }
    return hasBattery ? Math.abs(Number(battery.changeRate || 0)) : 0
  }
  readonly property string batteryWatts: {
    if (!hasBattery) return ""
    if (batteryRateText !== "") return batteryRateText
    var w = Math.abs(Number(battery.changeRate || 0))
    if (!(w > 0)) return ""
    var r = Math.round(w * 10) / 10
    return (r % 1 === 0 ? String(r) : r.toFixed(1)) + "W"
  }
  // Power profiles via Omarchy's helpers (avoids Quickshell's synchronous
  // PowerProfiles DBus init that can stall shell startup).
  property var powerProfiles: []
  property string activePowerProfile: ""
  property string _pendingProfile: ""

  function refreshBattery() {
    if (hasBattery && !batteryProc.running) batteryProc.running = true
    if (!profilesProc.running) profilesProc.running = true
  }
  function setPowerProfile(profile) {
    if (!profile) return
    activePowerProfile = profile
    if (profileSetProc.running) {
      _pendingProfile = profile
      return
    }
    _pendingProfile = ""
    profileSetProc.command = ["omarchy-powerprofiles-set", discharging ? "battery" : "ac", profile]
    profileSetProc.running = true
  }

  // ------------------------------------------- command-backed state
  property bool airplane: false
  property bool nightLight: false
  property bool dnd: false
  property real brightness: -1   // 0..1, -1 when the display has no backlight control

  function refresh() {
    rfkillProc.running = true
    nightProc.running = true
    dndProc.running = true
    brightProc.running = true
    refreshBattery()
  }

  function setAirplane(on) {
    airplane = on
    Quickshell.execDetached(["rfkill", on ? "block" : "unblock", "all"])
    settle.restart()
  }
  function setNightLight(on) {
    if (on === nightLight) return
    nightLight = on
    Quickshell.execDetached(["omarchy-toggle-nightlight"])
    settle.restart()
  }
  function setDnd(on) {
    dnd = on
    Quickshell.execDetached(["omarchy-shell", "-q", "notifications", "setDnd", on ? "on" : "off"])
    Quickshell.execDetached(["omarchy-shell", "-q", "omarchy.indicators", "refresh"])
    settle.restart()
  }
  function setBrightness(v) {
    brightness = Math.max(0.01, Math.min(1, v))
    brightSet.command = ["omarchy-brightness-display", "--no-osd", Math.round(brightness * 100) + "%"]
    brightSet.running = true
  }

  property Timer settle: Timer { interval: 800; onTriggered: sys.refresh() }

  property Process rfkillProc: Process {
    command: ["rfkill", "-J"]
    stdout: StdioCollector {
      onStreamFinished: {
        try {
          var list = JSON.parse(text).rfkilldevices || []
          var blocked = list.length > 0
          for (var i = 0; i < list.length; i++) if (list[i].soft !== "blocked") blocked = false
          sys.airplane = blocked
        } catch (e) {}
      }
    }
  }
  property Process nightProc: Process {
    command: ["hyprctl", "hyprsunset", "temperature"]
    stdout: StdioCollector {
      onStreamFinished: {
        var t = parseInt(String(text).trim(), 10)
        sys.nightLight = isFinite(t) && t > 0 && t < 6000
      }
    }
  }
  property Process dndProc: Process {
    command: ["omarchy-shell", "notifications", "isDnd"]
    stdout: StdioCollector { onStreamFinished: sys.dnd = String(text).trim() === "on" }
  }
  property Process brightProc: Process {
    command: ["brightnessctl", "-m", "-c", "backlight"]
    stdout: StdioCollector {
      onStreamFinished: {
        var parts = String(text).split("\n")[0].split(",")
        var pct = parseInt(String(parts[3] || "").replace("%", ""), 10)
        sys.brightness = isFinite(pct) ? pct / 100 : -1
      }
    }
  }
  property Process brightSet: Process {}
  property Process batteryProc: Process {
    command: ["omarchy-battery-status", "--shell"]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        var lines = String(text).split("\n")
        var map = {}
        for (var i = 0; i < lines.length; i++) {
          var tab = lines[i].indexOf("\t")
          if (tab > 0) map[lines[i].slice(0, tab)] = lines[i].slice(tab + 1).trim()
        }
        if (Object.keys(map).length === 0) return
        if (map.rate !== undefined) sys.batteryRateText = map.rate
        if (map.state !== undefined) sys.batteryStateText = map.state
        sys.batteryTimeText = map.time || ""
        sys.batterySizeText = map.size || ""
        sys.batteryHealthText = map.health || ""
        sys.batteryLimitState = map.limit_state || ""
        sys.batteryThresholdText = map.threshold || ""
      }
    }
  }
  property Process profilesProc: Process {
    command: ["omarchy-powerprofiles-list", "--active-state"]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        var lines = String(text).split("\n")
        var list = []
        var active = ""
        for (var i = 0; i < lines.length; i++) {
          var line = lines[i].trim()
          if (!line) continue
          var parts = line.split("\t")
          var name = parts[0].trim()
          if (!name) continue
          list.push(name)
          if (parts[1] && parts[1].trim() === "1") active = name
        }
        if (list.length === 0) return
        sys.powerProfiles = list
        if (active && !profileSetProc.running) sys.activePowerProfile = active
      }
    }
  }
  property Process profileSetProc: Process {
    onExited: function() {
      var queued = sys._pendingProfile
      sys._pendingProfile = ""
      if (queued && queued !== "") {
        command = ["omarchy-powerprofiles-set", sys.discharging ? "battery" : "ac", queued]
        running = true
        return
      }
      if (!profilesProc.running) profilesProc.running = true
    }
  }
}
