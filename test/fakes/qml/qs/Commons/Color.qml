pragma Singleton
import QtQuick

// Cores distintas entre si para o teste saber qual papel foi usado.
QtObject {
  property color foreground: "#111111"
  property color accent: "#222222"
  property color urgent: "#333333"
  property color warning: "#444444"
  readonly property QtObject popups: QtObject {
    property color text: "#777777"
  }
}
