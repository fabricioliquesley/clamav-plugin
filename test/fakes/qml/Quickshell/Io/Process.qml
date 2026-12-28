import QtQuick

// Fake do Process: só conhece "mkdir -p <pasta>", o único comando da pílula.
QtObject {
  id: root

  property var command: []
  property bool running: false

  signal exited(int exitCode, int exitStatus)

  // Assíncrono como o real: quem criou o processo já está ouvindo onExited.
  onRunningChanged: if (running) Qt.callLater(finish)

  function finish() {
    if (command[0] === "mkdir") FakeDisk.makeFolder(command[command.length - 1])
    running = false
    exited(0, 0)
  }
}
