pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Winarchy's own settings, shared by every plugin: pins, taskbar alignment,
// Start layout and effects. One JSON file the user owns,
// ~/.config/winarchy/settings.json, watched so a change from any surface
// (or by hand) shows everywhere at once.
QtObject {
  id: prefs

  readonly property string path: (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/winarchy/settings.json"

  readonly property var defaults: ({
    taskbarPins: ["folio", "omarchy-browser", "omarchy-terminal", "omawrite"],
    startPins: [
      "folio", "omarchy-browser", "omarchy-terminal", "omawrite", "omacalc", "plain",
      "omaview", "winarchy-settings", "btop", "org.gnome.Calculator", "signal", "spotify",
      "obsidian", "typora", "libreoffice-writer", "libreoffice-calc", "localsend", "xournalpp"
    ],
    taskbarAlignment: "center",
    startColor: true,   // false: the Start icon in white or black, by theme
    showStart: true,    // false: no Start button beside a camera notch, which opens Start instead
    showSearch: true,
    showTaskView: true,
    showBell: true,
    showBatteryPercent: false,
    showStayAwake: true,
    desktopIndicator: false,
    desktopIndicatorSide: "left",   // or "right": beside the hidden-icons chevron
    transparency: true,
    showRecommended: true,
    // Clock and short dates: a Qt date format, or "" for the language's own.
    timeFormat: "",
    dateFormat: ""
  })

  property var data: ({})

  function get(key) {
    var v = prefs.data[key]
    return v === undefined || v === null ? prefs.defaults[key] : v
  }

  function set(key, value) {
    var next = JSON.parse(JSON.stringify(prefs.data || {}))
    next[key] = value
    prefs.data = next
    file.setText(JSON.stringify(next, null, 2) + "\n")
  }

  // File Explorer: OpenXplorer when it is installed (winarchy mode windows
  // makes it the folder handler), else Omarchy's Folio. Pins saved as
  // "folio" follow it, so the default pins need no editing.
  readonly property string explorerId: {
    DesktopEntries.applications.values.length
    return DesktopEntries.byId("io.winspace.Development") ? "io.winspace.Development" : "folio"
  }
  readonly property string taskManagerId: {
    DesktopEntries.applications.values.length
    return DesktopEntries.byId("omatask") ? "omatask" : "btop"
  }
  function mapPins(list) {
    var out = []
    for (var i = 0; i < list.length; i++) {
      var id = list[i] === "folio" ? explorerId : list[i] === "btop" ? taskManagerId : list[i]
      if (out.indexOf(id) < 0) out.push(id)
    }
    return out
  }
  readonly property var taskbarPins: mapPins(get("taskbarPins"))
  readonly property var startPins: mapPins(get("startPins"))
  readonly property string taskbarAlignment: get("taskbarAlignment")

  function isTaskbarPinned(id) { return taskbarPins.indexOf(id) >= 0 }
  function isStartPinned(id) { return startPins.indexOf(id) >= 0 }

  function toggleTaskbarPin(id) {
    var pins = taskbarPins.slice()
    var i = pins.indexOf(id)
    if (i >= 0) pins.splice(i, 1); else pins.push(id)
    set("taskbarPins", pins)
  }
  function toggleStartPin(id) {
    var pins = startPins.slice()
    var i = pins.indexOf(id)
    if (i >= 0) pins.splice(i, 1); else pins.unshift(id)
    set("startPins", pins)
  }
  function moveStartPin(id, toIndex) {
    var pins = startPins.slice()
    var i = pins.indexOf(id)
    if (i < 0) return
    pins.splice(i, 1)
    pins.splice(Math.max(0, Math.min(pins.length, toIndex)), 0, id)
    set("startPins", pins)
  }
  function moveTaskbarPin(id, toIndex) {
    var pins = taskbarPins.slice()
    var i = pins.indexOf(id)
    if (i < 0) return
    pins.splice(i, 1)
    pins.splice(Math.max(0, Math.min(pins.length, toIndex)), 0, id)
    set("taskbarPins", pins)
  }

  property FileView file: FileView {
    path: prefs.path
    watchChanges: true
    printErrors: false
    onLoaded: {
      try {
        var parsed = JSON.parse(text())
        prefs.data = parsed && typeof parsed === "object" ? parsed : ({})
      } catch (e) {
        console.warn("winarchy: settings.json unreadable, using defaults:", e)
        prefs.data = ({})
      }
    }
    onLoadFailed: prefs.data = ({})
    onFileChanged: reload()
  }
}
