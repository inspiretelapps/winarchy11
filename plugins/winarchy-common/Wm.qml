pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland

// Window operations shared by the taskbar, Task View and Start: focus,
// restore, minimize (to the same special workspace Omarchy's dock uses, so
// either can bring a window back) and close.
QtObject {
  id: wm

  function addr(address) {
    var a = String(address || "").trim()
    if (a && a.indexOf("0x") !== 0) a = "0x" + a
    return /^0x[0-9a-f]+$/i.test(a) ? a : ""
  }

  function currentWorkspaceId() {
    var monitor = Hyprland.focusedMonitor
    return monitor && monitor.activeWorkspace ? monitor.activeWorkspace.id : -1
  }

  function isMinimized(toplevel) {
    return !!toplevel && !!toplevel.workspace && String(toplevel.workspace.name || "") === "special:minimized"
  }

  // Bring a window to the front, restoring it to the current workspace
  // first when it is minimized.
  function activate(address, minimized) {
    var a = addr(address)
    if (!a) return
    var target = "window = \"address:" + a + "\""
    if (minimized) {
      var ws = currentWorkspaceId()
      if (ws >= 1) Hyprland.dispatch("hl.dsp.window.move({ workspace = \"" + ws + "\", " + target + " })")
    }
    Hyprland.dispatch("hl.dsp.focus({ " + target + " })")
    Hyprland.dispatch(`function()
      local w = hl.get_window("address:${a}")
      if w and w.floating then hl.dispatch(hl.dsp.window.alter_zorder({ mode = "top", window = w })) end
    end`)
  }

  function minimize(address, workspaceId) {
    var a = addr(address)
    if (!a) return
    var target = "window = \"address:" + a + "\""
    if (workspaceId >= 1)
      Hyprland.dispatch("hl.dsp.window.tag({ tag = \"+omarchy-minimized-from-" + workspaceId + "\", " + target + " })")
    Hyprland.dispatch("hl.dsp.window.move({ workspace = \"special:minimized\", follow = false, " + target + " })")
  }

  function close(address) {
    var a = addr(address)
    if (a) Hyprland.dispatch("hl.dsp.window.close({ window = \"address:" + a + "\" })")
  }

  function toggleMaximize(address) {
    var a = addr(address)
    if (a) Hyprland.dispatch("hl.dsp.window.fullscreen({ mode = \"maximized\", action = \"toggle\", window = \"address:" + a + "\" })")
  }
}
