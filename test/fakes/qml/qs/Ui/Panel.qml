import QtQuick

// Mesmo ciclo de abrir/fechar do Panel do Omarchy 4.6.
Item {
  id: root

  property QtObject bar: null
  property string moduleName: ""
  property var settings: ({})
  property bool manageIpc: true
  property bool popoutSwitchClosing: false
  readonly property bool opened: controller.open
  readonly property QtObject controller: QtObject {
    property bool open: false
    function show() { open = true }
    function hide() { open = false }
  }

  function open() { controller.show() }
  function close() { controller.hide() }
  function closeForPopoutSwitch() { close() }

  function setting(name, fallback) {
    var value = settings ? settings[name] : undefined
    return value === undefined || value === null ? fallback : value
  }
}
