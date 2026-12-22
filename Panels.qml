import QtQuick
import "plugins/winarchy-common/Panels.js" as Names

// Winarchy's panels behind the plugin's single menu entry: Start (with search
// and Run), Quick Settings, the notification centre, Task View and Settings.
//
// Payload: {"panel": "start" | "quicksettings" | "notifcenter" | "taskview" |
// "settings", ...}. The rest of it goes to the panel. Each panel is loaded when
// it opens and dropped when it closes.
Item {
  id: root

  property var shell: null
  property var manifest: null

  // Always false, on purpose. The shell's toggle closes a plugin that says it
  // is open, whichever panel was asked for, so Win + A would close Start and
  // stop there. Saying "not open" brings every toggle to open() below, which
  // knows the panels apart.
  readonly property bool opened: false

  readonly property var slots: ({
    start: start, quicksettings: quicksettings, notifcenter: notifcenter,
    taskview: taskview, settings: settings
  })

  function open(payloadJson) {
    var payload = {}
    try { payload = JSON.parse(payloadJson || "{}") || {} } catch (e) { payload = {} }
    var name = Names.name(payload.panel) || "start"
    var slot = slots[name]
    if (slot.item && slot.item.opened === true) {
      closePanel(name)
      return
    }
    // Settings is a window and stays. The others lie over the desktop and
    // take the keyboard, so one makes way for the next.
    if (name !== "settings")
      for (var other in slots)
        if (other !== name && other !== "settings") slots[other].drop()
    slot.show(JSON.stringify(payload))
  }

  // From the shell: everything goes.
  function close() {
    for (var name in slots) slots[name].drop()
  }

  function closePanel(id) {
    var name = Names.name(id)
    if (name) slots[name].drop()
    for (var other in slots) if (slots[other].active) return
    // Nothing left open: let the shell unload this too.
    if (root.shell && typeof root.shell.hide === "function") root.shell.hide(Names.PLUGIN)
  }

  // What a panel sees as its shell.
  QtObject {
    id: host
    readonly property var appLibrary: root.shell ? root.shell.appLibrary : null
    function hide(id) { root.closePanel(id); return true }
  }

  component PanelSlot: Loader {
    id: slot
    property var pending: null
    active: false

    function show(payloadJson) {
      if (item) { item.open(payloadJson); return }
      pending = payloadJson
      active = true
    }
    function drop() {
      pending = null
      if (item) item.close()
      active = false
    }
    onLoaded: {
      item.shell = host
      if (pending !== null) item.open(pending)
      pending = null
    }
    onStatusChanged: if (status === Loader.Error) { console.warn("winarchy: could not load " + source); drop() }
  }

  PanelSlot { id: start; source: "plugins/winarchy.start/Start.qml" }
  PanelSlot { id: quicksettings; source: "plugins/winarchy.quicksettings/QuickSettings.qml" }
  PanelSlot { id: notifcenter; source: "plugins/winarchy.notifcenter/NotifCenter.qml" }
  PanelSlot { id: taskview; source: "plugins/winarchy.taskview/TaskView.qml" }
  PanelSlot { id: settings; source: "plugins/winarchy.settings/Settings.qml" }
}
