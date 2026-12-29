pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Notifications for the notification centre and the taskbar badge, read
// from Omarchy's own notification service store
// (~/.local/state/omarchy/notifications: live.json + history.json), so
// Winarchy adds no second notification daemon. "Clear" here hides entries
// from Winarchy's centre (a timestamp kept in ~/.local/state/winarchy);
// Omarchy's history is left as it is.
QtObject {
  id: notes

  readonly property string storeDir: Quickshell.env("HOME") + "/.local/state/omarchy/notifications"
  readonly property string stateFile: Quickshell.env("HOME") + "/.local/state/winarchy/notifications.json"

  property var live: []
  property var history: []
  property real clearedBefore: 0
  property real seenAt: 0
  property var dismissed: ({})

  function parse(text) {
    try { var v = JSON.parse(text); return Array.isArray(v) ? v : [] } catch (e) { return [] }
  }

  // Newest first, without what the user cleared, one row per notification.
  readonly property var entries: {
    var seen = {}
    var out = []
    var all = live.concat(history)
    for (var i = 0; i < all.length; i++) {
      var e = all[i]
      if (!e || !e.key || seen[e.key]) continue
      seen[e.key] = true
      if ((Number(e.ts) || 0) <= clearedBefore) continue
      if (dismissed[e.key]) continue
      out.push(e)
    }
    out.sort(function(a, b) { return (Number(b.ts) || 0) - (Number(a.ts) || 0) })
    return out.slice(0, 200)
  }

  readonly property int unread: {
    var n = 0
    for (var i = 0; i < entries.length; i++) if ((Number(entries[i].ts) || 0) > seenAt) n++
    return n
  }

  // Grouped by app, groups ordered by their newest notification.
  readonly property var groups: {
    var byApp = {}
    var order = []
    for (var i = 0; i < entries.length; i++) {
      var app = String(entries[i].app || entries[i].source || "Notifications")
      if (!byApp[app]) { byApp[app] = []; order.push(app) }
      byApp[app].push(entries[i])
    }
    return order.map(function(app) { return { app: app, items: byApp[app] } })
  }

  function save() {
    stateView.setText(JSON.stringify({ clearedBefore: clearedBefore, seenAt: seenAt, dismissed: dismissed }) + "\n")
  }
  function markSeen() { seenAt = Date.now() / 1000; save() }
  function clearAll() { clearedBefore = Date.now() / 1000; dismissed = ({}); save() }
  function dismiss(key) {
    var next = JSON.parse(JSON.stringify(dismissed))
    next[key] = true
    dismissed = next
    save()
  }
  function clearApp(app) {
    var next = JSON.parse(JSON.stringify(dismissed))
    for (var i = 0; i < entries.length; i++)
      if (String(entries[i].app || entries[i].source || "Notifications") === app) next[entries[i].key] = true
    dismissed = next
    save()
  }

  // Watched here, read within limits. A change during a read is read after it.
  component Store: QtObject {
    id: store
    required property string path
    property bool again: false
    signal content(string text)
    function read() { if (reader.running) again = true; else reader.running = true }
    property FileView watcher: FileView {
      path: store.path
      preload: false
      watchChanges: true
      printErrors: false
      onFileChanged: store.read()
    }
    property Bounded reader: Bounded {
      maxBytes: 4194304
      seconds: 5
      running: true
      argv: ["cat", "--", store.path]
      onOutput: function(text) { store.content(text) }
      onExited: if (store.again) { store.again = false; Qt.callLater(store.read) }
    }
  }
  property Store liveStore: Store { path: notes.storeDir + "/live.json"; onContent: function(text) { notes.live = notes.parse(text) } }
  property Store historyStore: Store { path: notes.storeDir + "/history.json"; onContent: function(text) { notes.history = notes.parse(text) } }
  property FileView stateView: FileView {
    path: notes.stateFile
    printErrors: false
    // First run: what was already there counts as read.
    onLoadFailed: { notes.seenAt = Date.now() / 1000; notes.save() }
    onLoaded: {
      try {
        var s = JSON.parse(text())
        notes.clearedBefore = Number(s.clearedBefore) || 0
        notes.seenAt = Number(s.seenAt) || 0
        notes.dismissed = s.dismissed && typeof s.dismissed === "object" ? s.dismissed : ({})
      } catch (e) {}
    }
  }
}
