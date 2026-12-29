import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import "../winarchy-common"
import "../winarchy-common/SettingsIndex.js" as SettingsIndex
import "../winarchy-common/Power.js" as Power

// Windows 11 Start: a search box across the top, a six-column grid of pinned
// apps with All apps behind it, recommended files, and the account and power
// buttons along the bottom. Typing anywhere searches apps, settings, files
// and folders. The same plugin draws the Run dialog (Win + R).
//
// Payload: {"mode": "start" | "search" | "run"}.
Item {
  id: root

  property var shell: null
  property var manifest: null

  property bool opened: false
  property string page: "start"        // start | all | search
  property bool runOpen: false
  property bool openedToSearch: false
  property string query: ""
  property double openedAt: Date.now()  // the "minutes ago" labels count from here

  readonly property string pluginId: (root.manifest && root.manifest.id) || "winarchy.start"
  readonly property var appLibrary: shell ? shell.appLibrary : null
  readonly property string home: Quickshell.env("HOME")

  Commons.Translations { id: tr; directory: Qt.resolvedUrl("i18n") }
  readonly property alias strings: tr

  // ------------------------------------------------------------ open/close
  function open(payloadJson) {
    var payload = {}
    try { payload = JSON.parse(payloadJson || "{}") || {} } catch (e) { payload = {} }
    var mode = String(payload.mode || "start")
    if (mode === "run") {
      root.opened = false
      root.runOpen = true
      runDialog.reset()
      return
    }
    root.runOpen = false
    root.query = ""
    root.openedToSearch = mode === "search"
    root.page = mode === "search" ? "search" : "start"
    root.openedAt = Date.now()
    if (!recent.running) recent.running = true
    startContent.reset()
    root.opened = true
    Qt.callLater(function() { startContent.focusSearch() })
  }

  function close() {
    root.opened = false
    root.runOpen = false
  }

  function dismiss() {
    root.close()
    if (root.shell && typeof root.shell.hide === "function") root.shell.hide(root.pluginId)
  }

  function toggleOther(id, payload) {
    root.dismiss()
    Quickshell.execDetached(["omarchy-shell", "shell", "toggle", id, JSON.stringify(payload || {})])
  }

  // --------------------------------------------------------------- apps
  function entries(query) {
    if (root.appLibrary) return root.appLibrary.sortedEntries(query || "")
    var all = DesktopEntries.applications.values.filter(function(e) { return !e.noDisplay })
    var q = String(query || "").toLowerCase()
    if (q) all = all.filter(function(e) { return String(e.name).toLowerCase().indexOf(q) >= 0 })
    return all.sort(function(a, b) { return String(a.name).localeCompare(String(b.name)) })
  }

  function iconFor(entry) {
    if (!entry) return Quickshell.iconPath("application-x-executable", true)
    var win11 = Win.appIcon([entry.icon, entry.id])
    if (win11) return win11
    if (root.appLibrary) return root.appLibrary.iconSource([entry.icon, entry.id])
    var p = Quickshell.iconPath(entry.icon || entry.id, true)
    return p.length > 0 ? p : Quickshell.iconPath("application-x-executable", true)
  }

  function nameFor(entry) {
    return root.appLibrary ? root.appLibrary.entryName(entry) : (entry ? entry.name : "")
  }

  function launch(entry) {
    if (!entry) return
    root.dismiss()
    if (root.appLibrary) root.appLibrary.launch(entry.id, entry.name)
    else entry.execute()
  }

  readonly property var pinnedEntries: {
    var revision = DesktopEntries.applications.values.length
    var out = []
    var pins = Prefs.startPins
    for (var i = 0; i < pins.length; i++) {
      var e = DesktopEntries.byId(pins[i])
      if (e && !e.noDisplay) out.push(e)
    }
    return out
  }

  function openSetting(item) {
    root.toggleOther("winarchy.settings", { page: item.page, section: item.section || "" })
  }

  function openPath(path) {
    root.dismiss()
    Quickshell.execDetached(["xdg-open", path])
  }

  function openLocation(path) {
    root.dismiss()
    var dir = String(path).replace(/\/[^\/]*$/, "") || "/"
    Quickshell.execDetached(["winarchy", "files", dir])
  }

  function copyText(text) {
    Quickshell.execDetached(["wl-copy", "--", text])
  }

  function power(argv) {
    root.dismiss()
    Quickshell.execDetached(argv)
  }

  // ------------------------------------------------------ recent files
  // From the freedesktop recent-files list every GTK/Qt app writes to.
  property var recentFiles: []

  // The end of it, where new files are added: it can grow without limit.
  Bounded {
    id: recent
    maxBytes: 2097152
    seconds: 3
    argv: ["--tail", root.home + "/.local/share/recently-used.xbel"]
    running: true
    // The menu stays loaded between openings: only redraw a list that changed.
    onOutput: function(text) {
      var files = root.parseRecent(text)
      if (JSON.stringify(files) !== JSON.stringify(root.recentFiles)) root.recentFiles = files
    }
  }

  function parseRecent(xml) {
    var out = []
    var seen = {}
    var entries = xml.split("</bookmark>").slice(-20000)
    for (var i = 0; i < entries.length; i++) {
      var start = entries[i].lastIndexOf("<bookmark ")
      if (start < 0 || entries[i].length - start > 65536) continue
      var entry = entries[i].slice(start)
      var tag = entry.slice(0, entry.indexOf(">") + 1)
      var href = (/\shref="([^"]+)"/.exec(tag) || [])[1] || ""
      if (href.indexOf("file://") !== 0) continue
      var path
      try { path = root.unescapeXml(decodeURIComponent(root.unescapeXml(href.slice(7)))) } catch (e) { continue }
      if (path.indexOf("/.cache/") >= 0 || seen[path]) continue
      seen[path] = true
      var modified = (/\smodified="([^"]+)"/.exec(tag) || [])[1] || ""
      var mime = (/mime-type\s+type="([^"]+)"/.exec(entry) || [])[1] || ""
      out.push({ path: path, name: path.slice(path.lastIndexOf("/") + 1), modified: Date.parse(modified) || 0, mime: mime })
    }
    out.sort(function(a, b) { return b.modified - a.modified })
    return out.slice(0, 12)
  }

  function unescapeXml(s) {
    return String(s).replace(/&lt;/g, "<").replace(/&gt;/g, ">").replace(/&quot;/g, "\"").replace(/&apos;/g, "'").replace(/&amp;/g, "&")
  }

  function mimeIcon(mime, path) {
    var names = []
    if (mime) names.push(mime.replace("/", "-"))
    if (mime) names.push(mime.split("/")[0] + "-x-generic")
    if (/\/$/.test(path || "")) names.push("folder")
    names.push("text-x-generic")
    for (var i = 0; i < names.length; i++) {
      var p = Quickshell.iconPath(names[i], true)
      if (p.length > 0) return p
    }
    return ""
  }

  function ago(ms) {
    var diff = Math.max(0, root.openedAt - ms) / 1000
    if (diff < 60) return tr.t("justNow")
    if (diff < 3600) return tr.tn("minutesAgo", Math.floor(diff / 60)).arg(Math.floor(diff / 60))
    var d = new Date(ms)
    var today = new Date(); today.setHours(0, 0, 0, 0)
    if (d >= today) return tr.tn("hoursAgo", Math.floor(diff / 3600)).arg(Math.floor(diff / 3600))
    var locale = Qt.locale(Commons.I18n.formatLocale)
    if (d >= new Date(today.getTime() - 86400000)) return tr.t("yesterdayAt").arg(Win.formatTime(d))
    return Win.formatDate(d)
  }

  // --------------------------------------------------------------- search
  property var fileHits: []
  property var folderHits: []

  onQueryChanged: {
    if (root.query.length > 0 && root.page !== "search") root.page = "search"
    if (root.query.length === 0 && root.page === "search") root.page = "start"
    root.fileHits = []
    root.folderHits = []
    if (root.query.trim().length >= 2) fileTimer.restart()
  }
  Timer {
    id: fileTimer
    interval: 180
    onTriggered: {
      filesProc.running = false
      foldersProc.running = false
      filesProc.argv = ["fd", "--type", "f", "--fixed-strings", "--ignore-case", "--max-results", "30", "--max-depth", "7", "--absolute-path", "--", root.query.trim(), root.home]
      foldersProc.argv = ["fd", "--type", "d", "--fixed-strings", "--ignore-case", "--max-results", "12", "--max-depth", "6", "--absolute-path", "--", root.query.trim(), root.home]
      filesProc.running = true
      foldersProc.running = true
    }
  }
  Bounded {
    id: filesProc
    maxBytes: 262144
    seconds: 5
    onOutput: function(text) { root.fileHits = root.splitPaths(text, false) }
  }
  Bounded {
    id: foldersProc
    maxBytes: 262144
    seconds: 5
    onOutput: function(text) { root.folderHits = root.splitPaths(text, true) }
  }
  function splitPaths(text, folders) {
    return String(text).split("\n").filter(function(l) { return l.length > 0 }).map(function(p) {
      p = p.replace(/\/$/, "")
      return { path: p, name: p.slice(p.lastIndexOf("/") + 1), folder: folders }
    }).sort(function(a, b) { return a.path.length - b.path.length })
  }

  // Flat, ordered results; the first is the best match.
  readonly property var results: {
    var q = root.query.trim()
    if (!q) return []
    var out = []
    var apps = root.entries(q).slice(0, 8)
    var sets = SettingsIndex.search(q)
    for (var i = 0; i < apps.length; i++) out.push({ kind: "app", entry: apps[i], name: root.nameFor(apps[i]) })
    for (var j = 0; j < sets.length; j++) out.push({ kind: "setting", setting: sets[j], name: sets[j].name })
    for (var k = 0; k < root.folderHits.length && k < 5; k++) out.push({ kind: "folder", path: root.folderHits[k].path, name: root.folderHits[k].name })
    for (var l = 0; l < root.fileHits.length && l < 8; l++) out.push({ kind: "file", path: root.fileHits[l].path, name: root.fileHits[l].name })
    // A setting whose name starts with the query beats an app that only
    // contains it.
    if (out.length > 1 && out[0].kind === "app" && sets.length > 0
        && String(sets[0].name).toLowerCase().indexOf(q.toLowerCase()) === 0
        && String(out[0].name).toLowerCase().indexOf(q.toLowerCase()) !== 0) {
      var idx = apps.length
      var best = out.splice(idx, 1)[0]
      out.unshift(best)
    }
    out.push({ kind: "web", name: q })
    return out
  }

  function activate(result) {
    if (!result) return
    if (result.kind === "app") root.launch(result.entry)
    else if (result.kind === "setting") root.openSetting(result.setting)
    else if (result.kind === "file" || result.kind === "folder") root.openPath(result.path)
    else if (result.kind === "web") {
      root.dismiss()
      Quickshell.execDetached(["xdg-open", "https://duckduckgo.com/?q=" + encodeURIComponent(result.name)])
    }
  }

  // ------------------------------------------------------------------- UI
  Flyout {
    id: flyout
    open: root.opened
    namespace: "winarchy-start"
    // Beside a camera notch, Start is at the left end of the taskbar and
    // Search is the notch: each opens under its own button. With the Start
    // button hidden, the notch opens both.
    align: Win.notchFor(targetScreen) && !root.openedToSearch && Prefs.get("showStart") !== false ? "left" : "center"
    cardWidth: Win.px(642)
    cardHeight: Win.px(726)
    radius: Win.radiusStart
    cardColor: Win.acrylicStart
    rise: Win.px(16)
    quick: true
    onDismissed: root.dismiss()

    StartContent {
      id: startContent
      anchors.fill: parent
      start: root
    }
  }

  RunDialog {
    id: runDialog
    start: root
    open: root.runOpen
  }
}
