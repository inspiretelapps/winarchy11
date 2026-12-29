import QtQuick
import "../winarchy-common"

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
  Bounded {
    id: running
    argv: probe.command
    maxBytes: 1048576
    seconds: 20
    onOutput: function(text) { probe.text = text.trim(); probe.done(probe.text) }
  }
}
