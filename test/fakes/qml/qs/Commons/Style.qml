pragma Singleton
import QtQuick

// Tokens do Style do Omarchy 4.6 usados pelo plugin.
QtObject {
  property bool reduceMotion: false
  readonly property int cornerRadius: 0
  readonly property int normalBorderWidth: 1
  readonly property real normalFillAlpha: 0.04

  readonly property QtObject font: QtObject {
    readonly property string family: "monospace"
    readonly property int caption: 10
    readonly property int bodySmall: 11
    readonly property int body: 12
    readonly property int title: 14
    readonly property int icon: 14
    readonly property int display: 24
  }
  readonly property QtObject spacing: QtObject {
    readonly property int controlGap: 8
    readonly property int labelGap: 4
    readonly property int rowGap: 8
    readonly property int panelGap: 14
    readonly property int popupPadding: 14
  }

  function duration(ms) {
    return reduceMotion ? 0 : ms
  }

  function space(px) {
    return px
  }
}
