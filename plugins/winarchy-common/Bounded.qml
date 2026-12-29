import QtQuick
import Quickshell.Io

// Runs `argv` and gives what it printed to onOutput, within limits: at most
// maxBytes, in at most `seconds`. Over either, onOutput is not called, so
// whoever uses it keeps what it had. Stopping it stops the command too.
Process {
  id: bounded
  property var argv: []
  property int maxBytes: 65536
  property int seconds: 10
  signal output(string text)
  readonly property string _script: decodeURIComponent(String(Qt.resolvedUrl("bounded.sh")).replace(/^[a-z]+:\/\//, ""))
  command: argv && argv.length ? ["timeout", "-k", "1", String(seconds), "bash", _script, String(maxBytes)].concat(argv) : []
  stdout: StdioCollector {
    waitForEnd: true
    onStreamFinished: {
      var all = String(text)
      if (all.indexOf("ok\n") === 0) bounded.output(all.slice(3))
    }
  }
}
