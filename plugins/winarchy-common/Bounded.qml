import QtQuick
import Quickshell.Io

// Runs `argv` and gives what it printed to onOutput, within limits: at most
// maxBytes, in at most `seconds`. When it goes over either, fails or is
// stopped, onOutput is not called, so whoever uses it keeps what it had.
// Stopping it stops the command too.
Process {
  id: bounded
  property var argv: []
  property int maxBytes: 65536
  property int seconds: 10
  signal output(string text)
  readonly property string _script: decodeURIComponent(String(Qt.resolvedUrl("bounded.sh")).replace(/^[a-z]+:\/\//, ""))
  command: argv && argv.length ? ["timeout", "-k", "1", String(seconds), "bash", _script, String(maxBytes)].concat(argv) : []

  // The end of the output and the exit come in either order: it takes both.
  property var _text: null
  property var _good: null
  function _settle() {
    if (_text === null || _good === null) return
    var text = _text, good = _good
    _text = null
    _good = null
    if (good) bounded.output(text)
  }
  onStarted: { _text = null; _good = null }
  onExited: function(code, status) { _good = code === 0 && status === 0; _settle() }
  stdout: StdioCollector {
    waitForEnd: true
    onStreamFinished: { bounded._text = String(text); bounded._settle() }
  }
}
