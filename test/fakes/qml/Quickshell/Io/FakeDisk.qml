pragma Singleton
import QtQuick

// Disco em memória usado pelos fakes de FileView e Process.
QtObject {
  id: root

  property var files: ({})
  property var folders: ({})
  property var calls: []
  property var results: ({})

  signal changed(string path)

  function reset() {
    files = ({})
    folders = ({})
    calls = []
    results = ({})
  }

  function folderOf(path) {
    return path.slice(0, path.lastIndexOf("/"))
  }

  function makeFolder(path) {
    folders[path] = true
  }

  function write(path, content) {
    makeFolder(folderOf(path))
    files[path] = content
    changed(path)
  }

  function remove(path) {
    delete files[path]
    changed(path)
  }
}
