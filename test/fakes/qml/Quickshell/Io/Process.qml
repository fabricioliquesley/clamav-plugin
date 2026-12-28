import QtQuick
import Quickshell

// Fake do Process: registra os argumentos em FakeDisk.calls e responde com
// FakeDisk.results[<primeiro argumento>] = { code, out, err }.
QtObject {
  id: root

  property var command: []
  property bool running: false
  property StdioCollector stdout: null
  property StdioCollector stderr: null

  signal exited(int exitCode, int exitStatus)

  // Assíncrono como o real: quem criou o processo já está ouvindo onExited.
  onRunningChanged: if (running) Qt.callLater(finish)

  function finish() {
    var args = command.slice(1)
    var result = FakeDisk.results[args[0]] || {}
    FakeDisk.calls = FakeDisk.calls.concat([args])
    if (args[0] === "recover")
      FakeDisk.makeFolder((Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/clamav-widget")
    if (stdout) stdout.text = result.out || ""
    if (stderr) stderr.text = result.err || ""
    running = false
    exited(result.code || 0, 0)
  }
}
