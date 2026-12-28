import QtQuick
import Quickshell.Io

// Texto de um arquivo de estado do wrapper, vazio se ele não existir.
//
// São dois FileView porque reload() se junta a uma leitura em segundo plano já
// iniciada e pode devolver o conteúdo de um current.json recém-apagado, o que
// prenderia a pílula em "varrendo…". Mesmo padrão do Commons.WatchedFile, que
// só existe a partir do Omarchy 4.6 (docs/omarchy-api.md).
QtObject {
  id: root

  property string path: ""
  readonly property string text: reader.text()
  readonly property bool present: text.trim() !== ""

  // Rearma a vigia antes de ler, para não perder uma mudança entre as duas.
  function reread() {
    watcher.reload()
    reader.reload()
  }

  readonly property FileView reader: FileView {
    path: root.path
    printErrors: false
    preload: false
    blockAllReads: true
  }

  readonly property FileView watcher: FileView {
    path: root.path
    watchChanges: true
    printErrors: false
    preload: false
    onFileChanged: root.reread()
  }
}
