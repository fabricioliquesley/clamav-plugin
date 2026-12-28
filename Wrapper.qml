import QtQuick
import Quickshell.Io
import "Model.js" as Model

// Uma chamada ao bin/clamav-scan. Os argumentos vão direto ao processo, sem
// shell, então caminhos com espaço ou aspas não precisam de escape.
Process {
  id: root

  readonly property string path: Model.localPath(Qt.resolvedUrl("bin/clamav-scan"))

  signal finished(int exitCode, string output, string errorOutput)

  function start(args) {
    if (running) return
    command = [path].concat(args)
    running = true
  }

  stdout: StdioCollector { id: output; waitForEnd: true }
  stderr: StdioCollector { id: errorOutput; waitForEnd: true }
  onExited: function(exitCode) { root.finished(exitCode, output.text, errorOutput.text) }
}
