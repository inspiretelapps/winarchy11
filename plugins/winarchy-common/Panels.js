.pragma library

// Winarchy is one Omarchy plugin with several panels. The shell only knows
// the plugin, so which panel a call means travels in the payload:
//
//   omarchy-shell shell toggle io.github.inspiretelapps.winarchy '{"panel":"start"}'
//
// Panels.qml, at the plugin's root, reads it. The rest of the code goes on
// calling a panel "winarchy.start", "winarchy.settings" and so on.
var PLUGIN = "io.github.inspiretelapps.winarchy"
var PANELS = ["start", "quicksettings", "notifcenter", "taskview", "settings"]

function name(id) {
  var n = String(id || "").replace(/^winarchy\./, "")
  return PANELS.indexOf(n) >= 0 ? n : ""
}

function payload(id, extra) {
  var out = { panel: name(id) }
  for (var key in (extra || {})) out[key] = extra[key]
  return JSON.stringify(out)
}

// The same as a command, for code that has no shell object to call.
function command(id, extra) {
  return ["omarchy-shell", "shell", "toggle", PLUGIN, payload(id, extra)]
}
