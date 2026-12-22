pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Which desktop is on, from the file `winarchy mode` writes. The plugin stays
// enabled in Omarchy mode too (for its button on the bar), so whatever belongs
// to the Windows desktop alone looks here first.
QtObject {
  id: mode

  property string current: "omarchy"
  readonly property bool windows: current === "windows"

  property FileView file: FileView {
    path: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/winarchy/mode"
    watchChanges: true
    printErrors: false
    onLoaded: mode.current = String(text()).trim() || "omarchy"
    onLoadFailed: mode.current = "omarchy"
    onFileChanged: reload()
  }

  // A file that is not there yet cannot be watched, and before setup it is
  // not: look for it now and then, until it is.
  property Timer waiting: Timer {
    interval: 3000
    repeat: true
    running: !mode.file.loaded
    onTriggered: mode.file.reload()
  }
}
