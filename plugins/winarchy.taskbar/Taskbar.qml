import QtQuick
import QtQuick.Window
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "../winarchy-common"
import "../winarchy-common/Panels.js" as Panels
import "../winarchy-common/TaskModel.js" as TaskModel

// The middle of a Windows 11 taskbar: Start, Search, Task View, then the
// pinned and running apps. A running app has a short dot under it, the
// active one a longer accent bar. Click launches, brings forward, or
// minimizes the active window; hovering shows live window previews; right
// click opens the jump list.
BarWidget {
  id: root
  moduleName: "winarchy.taskbar"
  // As wide as the bar, so a right click on the empty taskbar lands here (the
  // bar itself has no menu there), and so a drag there does not move the bar to
  // another edge (BarLock). The sections beside it are drawn above it and keep
  // their own clicks.
  readonly property real barWidth: root.QsWindow.window ? root.QsWindow.window.width : 0
  implicitWidth: Math.max(row.implicitWidth + Win.px(8), barWidth)
  implicitHeight: barSize

  // Center, or left-aligned when Settings put the taskbar in the left section.
  property string region: "center"
  function findRegion() {
    for (var p = root.parent; p; p = p.parent)
      if (p.region !== undefined && typeof p.region === "string") return p.region
    return "center"
  }
  onParentChanged: region = findRegion()
  Component.onCompleted: region = findRegion()

  BarLock { widget: root }

  Translations { id: tr; directory: Qt.resolvedUrl("i18n") }
  readonly property alias strings: tr

  readonly property var shellRef: root.bar ? root.bar.shell : null
  readonly property var appLibrary: shellRef ? shellRef.appLibrary : null
  readonly property real slot: Win.px(40)
  readonly property real iconSize: Win.px(24)

  // ------------------------------------------------------------- helpers
  function toggleOverlay(id, payload) {
    var shell = root.shellRef
    if (shell && typeof shell.toggle === "function" && shell.toggle(Panels.PLUGIN, Panels.payload(id, payload))) return
    root.bar.run(Panels.command(id, payload).map(Util.shellQuote).join(" "))
  }

  function launchEntry(id) {
    var entry = DesktopEntries.byId(id)
    if (!entry) return
    if (root.appLibrary) root.appLibrary.launch(entry.id, entry.name)
    else entry.execute()
  }

  // ------------------------------------------------------- window model
  readonly property var terminalEntries: {
    var values = DesktopEntries.applications.values
    var out = []
    for (var i = 0; i < values.length; i++) {
      var e = values[i]
      if (e.runInTerminal || String(e.execString || "").indexOf("--app-id=") >= 0)
        out.push({ id: e.id, execString: e.execString, command: e.command, runInTerminal: e.runInTerminal })
    }
    return out
  }
  readonly property var webAppEntries: {
    var values = DesktopEntries.applications.values
    var out = []
    for (var i = 0; i < values.length; i++) {
      if (String(values[i].startupClass || "").indexOf("chrome-") === 0)
        out.push({ id: values[i].id, startupClass: values[i].startupClass })
    }
    return out
  }

  function entryForAppId(appId) {
    var entry = DesktopEntries.heuristicLookup(appId)
    if (entry) return entry
    var id = TaskModel.claimingEntryId(appId, root.terminalEntries) || TaskModel.webAppEntryId(appId, root.webAppEntries)
    return id ? DesktopEntries.byId(id) : null
  }

  readonly property var pinned: {
    var revision = DesktopEntries.applications.values.length
    return Prefs.taskbarPins.map(TaskModel.normalizeId).filter(function(id) { return !!DesktopEntries.byId(id) })
  }

  readonly property var items: {
    var pins = root.pinned
    var windows = []
    var toplevels = Hyprland.toplevels.values
    for (var i = 0; i < toplevels.length; i++) {
      var t = toplevels[i].wayland
      if (!t || !t.appId) continue
      var ws = toplevels[i].workspace
      var minimized = !!ws && TaskModel.isMinimizedWorkspace(ws.name)
      if (t.parent && !minimized) continue
      var entry = root.entryForAppId(t.appId)
      windows.push({
        key: entry ? TaskModel.standInKey(entry.id, entry.categories, pins) : t.appId,
        hasEntry: !!entry && !entry.noDisplay,
        workspaceId: ws ? ws.id : -1,
        minimized: minimized,
        address: toplevels[i].address,
        title: toplevels[i].title || t.title || "",
        toplevel: t
      })
    }
    return TaskModel.buildItems(pins, windows)
  }

  function iconFor(item) {
    var entry = DesktopEntries.byId(item.key)
    var candidates = TaskModel.iconCandidates(entry ? entry.icon : "", item.key)
    var win11 = Win.appIcon(candidates)
    if (win11) return win11
    if (root.appLibrary) return root.appLibrary.iconSource(candidates)
    for (var i = 0; i < candidates.length; i++) {
      var p = Quickshell.iconPath(candidates[i], true)
      if (p.length > 0) return p
    }
    return Quickshell.iconPath("application-x-executable", true)
  }

  function nameFor(item) {
    var entry = DesktopEntries.byId(item.key)
    if (entry && entry.name) return entry.name
    return item.windows.length > 0 ? (item.windows[0].title || item.key) : item.key
  }

  function isActive(item) {
    for (var i = 0; i < item.windows.length; i++) if (item.windows[i].toplevel.activated) return true
    return false
  }

  function click(item, button) {
    if (item.windows.length === 0) { root.launchEntry(item.key); return }
    if (item.windows.length > 1) { button.showPreviews(true); return }
    var w = item.windows[0]
    if (w.toplevel.activated && !w.minimized) Wm.minimize(w.address, w.workspaceId)
    else Wm.activate(w.address, w.minimized)
  }

  // ----------------------------------------------------------------- UI
  // Right click on empty taskbar space: Windows 11's taskbar menu.
  MouseArea {
    anchors.fill: parent
    acceptedButtons: Qt.RightButton
    onClicked: function(m) {
      menuPoint.x = m.x
      menuPoint.y = 0
      taskbarMenu.popup(menuPoint, 0, 0, [
        { text: tr.t("systemMonitor"), icon: "data_usage", action: function() { root.bar.run("winarchy taskmgr") } },
        { separator: true },
        { text: tr.t("taskbarSettings"), icon: "settings", action: function() { root.toggleOverlay("winarchy.settings", { page: "personalization", section: "taskbar" }) } }
      ])
    }
  }
  Item { id: menuPoint; width: 1; height: 1 }
  ContextMenu { id: taskbarMenu; menuWidth: Win.px(200) }

  Row {
    id: row
    anchors.verticalCenter: parent.verticalCenter
    anchors.horizontalCenter: root.region === "left" ? undefined : parent.horizontalCenter
    anchors.left: root.region === "left" ? parent.left : undefined
    spacing: Win.px(4)

    // Start
    SubtleButton {
      id: startButton
      width: root.slot
      height: root.slot
      anchors.verticalCenter: parent.verticalCenter
      acceptedButtons: Qt.LeftButton | Qt.RightButton
      onClicked: function(m) {
        if (m.button === Qt.RightButton) root.openQuickLink(startButton)
        else root.toggleOverlay("winarchy.start", { mode: "start" })
      }
      // Winarchy's logo: the Omarchy symbol, split into four blocks. Drawn on
      // a 52 px grid so its lines and gaps land on whole pixels at the usual
      // 26 px on a 2x screen.
      Image {
        readonly property int edge: Math.round(root.iconSize * 1.08)
        anchors.centerIn: parent
        width: edge
        height: edge
        source: Qt.resolvedUrl(Prefs.get("startColor") ? "start-color.svg" : Win.dark ? "start-dark.svg" : "start-light.svg")
        sourceSize: Qt.size(edge * Screen.devicePixelRatio, edge * Screen.devicePixelRatio)
        scale: startButton.pressed ? 0.86 : 1
        Behavior on scale { NumberAnimation { duration: Win.duration(100); easing.type: Easing.OutCubic } }
      }
    }

    // Search: a pill on wide screens, the glyph alone on narrow ones.
    SubtleButton {
      id: searchButton
      visible: Prefs.get("showSearch")
      readonly property bool wide: root.barWidth === 0 || root.barWidth >= 1280
      width: wide ? Win.px(196) : root.slot
      height: wide ? Win.px(34) : root.slot
      radius: wide ? height / 2 : Win.radiusControl
      anchors.verticalCenter: parent.verticalCenter
      color: wide ? (pressed ? Win.controlPressed : (hovered ? Win.controlHover : Win.control)) : (pressed ? Win.subtlePressed : (hovered ? Win.subtleHover : "transparent"))
      border.width: wide ? 1 : 0
      border.color: Win.stroke
      onClicked: root.toggleOverlay("winarchy.start", { mode: "search" })
      Row {
        anchors.left: parent.left
        anchors.leftMargin: searchButton.wide ? Win.px(12) : 0
        anchors.horizontalCenter: searchButton.wide ? undefined : parent.horizontalCenter
        anchors.verticalCenter: parent.verticalCenter
        spacing: Win.px(10)
        FluentIcon {
          name: "search"
          size: Win.px(searchButton.wide ? 16 : 20)
          anchors.verticalCenter: parent.verticalCenter
        }
        Label {
          visible: searchButton.wide
          text: tr.t("searchPlaceholder")
          secondary: true
          anchors.verticalCenter: parent.verticalCenter
        }
      }
    }

    // Task View
    SubtleButton {
      id: taskViewButton
      visible: Prefs.get("showTaskView")
      width: root.slot
      height: root.slot
      anchors.verticalCenter: parent.verticalCenter
      onClicked: root.toggleOverlay("winarchy.taskview", {})
      TaskViewGlyph { anchors.centerIn: parent; size: root.iconSize }
    }

    // Apps
    Repeater {
      model: root.items
      delegate: AppButton {
        required property var modelData
        item: modelData
        taskbar: root
        anchors.verticalCenter: parent ? parent.verticalCenter : undefined
      }
    }
  }

  // The Start button's right-click menu: Windows' "quick link" menu.
  ContextMenu { id: quickLinks; menuWidth: Win.px(220) }

  function openQuickLink(anchor) {
    quickLinks.popup(anchor, 0, 0, [
      { text: tr.t("settings"), icon: "settings", action: function() { root.toggleOverlay("winarchy.settings", {}) } },
      { text: tr.t("systemMonitor"), icon: "data_usage", action: function() { root.bar.run("winarchy taskmgr") } },
      { text: tr.t("network"), icon: "globe", action: function() { root.toggleOverlay("winarchy.quicksettings", { page: "wifi" }) } },
      { text: tr.t("terminal"), icon: "window_apps", action: function() { root.bar.run("omarchy-launch-terminal") } },
      { text: tr.t("files"), icon: "folder", action: function() { root.bar.run("winarchy files") } },
      { separator: true },
      { text: tr.t("run"), icon: "open", action: function() { root.toggleOverlay("winarchy.start", { mode: "run" }) } },
      { text: tr.t("lock"), icon: "lock_closed", action: function() { root.bar.run("omarchy-system-lock") } },
      { text: tr.t("signOut"), icon: "sign_out", action: function() { root.bar.run("omarchy system logout") } },
      { text: tr.t("sleep"), icon: "weather_moon", action: function() { root.bar.run("omarchy system suspend") } },
      { text: tr.t("restart"), icon: "arrow_clockwise", action: function() { root.bar.run("omarchy system reboot") } },
      { text: tr.t("shutDown"), icon: "power", action: function() { root.bar.run("omarchy system shutdown") } },
      { separator: true },
      { text: tr.t("desktop"), icon: "desktop", action: function() { root.bar.run("winarchy show-desktop") } }
    ])
  }
}
