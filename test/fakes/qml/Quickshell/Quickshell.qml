pragma Singleton
import QtQuick

// Fake do Quickshell: variáveis de ambiente definidas pelo teste.
QtObject {
  property var environment: ({ HOME: "/home/teste" })

  function env(name) {
    return environment[name] === undefined ? null : environment[name]
  }
}
