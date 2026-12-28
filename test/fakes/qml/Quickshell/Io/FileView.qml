import QtQuick

// Fake do FileView: como no real, só vigia se a pasta já existir quando o
// caminho é definido, e text() só muda depois de reload().
QtObject {
  id: root

  property string path: ""
  property bool watchChanges: false
  property bool printErrors: true
  property bool preload: true
  property bool blockAllReads: false
  property string snapshot: ""
  property bool watching: false

  signal fileChanged()

  function text() {
    return snapshot
  }

  function reload() {
    snapshot = FakeDisk.files[path] || ""
    watching = watchChanges && FakeDisk.folders[FakeDisk.folderOf(path)] === true
  }

  onPathChanged: reload()

  readonly property Connections disk: Connections {
    target: FakeDisk
    function onChanged(path) {
      if (root.watching && path === root.path) root.fileChanged()
    }
  }
}
