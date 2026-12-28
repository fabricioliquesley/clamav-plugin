import QtQuick
import Quickshell
import Quickshell.Io
import "Model.js" as Model

// Estado das varreduras, lido dos arquivos que o bin/clamav-scan grava.
QtObject {
  id: root

  readonly property string stateDir: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/clamav-widget"
  property bool folderReady: false
  property date today: new Date()

  readonly property var scans: Model.parseHistory(history.text)
  readonly property int daysSinceFull: Model.daysSince(Model.lastFullScan(scans), today)
  readonly property bool running: current.present
  // Só a presença conta: um alerta ilegível não pode sumir em silêncio (RF8).
  readonly property bool hasAlert: alert.present

  onScansChanged: today = new Date()

  function pathOf(name) {
    return folderReady ? stateDir + "/" + name : ""
  }

  // O FileView só vigia um arquivo se a pasta já existir; sem isto a primeira
  // varredura não apareceria até o shell reiniciar.
  readonly property Process createFolder: Process {
    command: ["mkdir", "-p", root.stateDir]
    running: true
    onExited: root.folderReady = true
  }

  readonly property StateFile history: StateFile { path: root.pathOf("scans.jsonl") }
  readonly property StateFile current: StateFile { path: root.pathOf("current.json") }
  readonly property StateFile alert: StateFile { path: root.pathOf("alert.json") }

  readonly property Timer dayRollover: Timer {
    interval: 3600000
    repeat: true
    running: true
    onTriggered: root.today = new Date()
  }
}
