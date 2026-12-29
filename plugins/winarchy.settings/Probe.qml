import QtQuick
import Quickshell.Io

// Runs a command and keeps its output, for showing real system state.
// Runs once when created and again on refresh(), for 20 seconds at most.
Item {
  id: probe
  property var command: []
  property string text: ""
  property bool busy: running.running
  property bool autoRun: true
  signal done(string text)
  function refresh() { if (command && command.length) { running.running = false; running.running = true } }
  Component.onCompleted: if (autoRun) refresh()
  Process {
    id: running
    command: probe.command && probe.command.length ? ["timeout", "-k", "1", "20"].concat(probe.command) : []
    stdout: StdioCollector {
      onStreamFinished: { probe.text = String(text).trim(); probe.done(probe.text) }
    }
  }
}
