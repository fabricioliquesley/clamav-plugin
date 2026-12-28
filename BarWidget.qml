import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "Model.js" as Model

// Pílula da barra: há quantos dias não há varredura completa (RF4).
BarWidget {
  id: root

  readonly property int warnDays: Model.threshold(setting("warnDays", 7), 7)
  readonly property int urgentDays: Model.threshold(setting("urgentDays", 14), 14)
  readonly property string pillState: Model.pillState(scanState.daysSinceFull, scanState.running, scanState.hasAlert, warnDays, urgentDays)

  readonly property color neutralColor: bar ? bar.barForeground : Commons.Color.foreground
  readonly property color urgentColor: bar ? bar.urgent : Commons.Color.urgent
  readonly property color stateColor: {
    if (pillState === "infected" || pillState === "overdue") return urgentColor
    if (pillState === "stale" || pillState === "never") return Commons.Color.accent
    return neutralColor
  }

  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  ScanState {
    id: scanState
  }

  // A pulsação fica fora do botão, que já controla a própria opacidade.
  Item {
    id: pulseLayer
    objectName: "pulseLayer"
    readonly property bool pulsing: scanState.running && !Style.reduceMotion
    anchors.fill: parent

    SequentialAnimation on opacity {
      running: pulseLayer.pulsing
      loops: Animation.Infinite
      onStopped: pulseLayer.opacity = 1

      NumberAnimation { to: 0.55; duration: Style.duration(950); easing.type: Easing.InOutSine }
      NumberAnimation { to: 1; duration: Style.duration(950); easing.type: Easing.InOutSine }
    }

    BarIconButton {
      id: button
      objectName: "pill"
      anchors.fill: parent
      bar: root.bar
      text: Model.pillIcon(root.pillState)
      labelText: root.vertical ? "" : Model.pillText(scanState.daysSinceFull, scanState.running)
      tooltipText: Model.tooltip(scanState.daysSinceFull, scanState.running, scanState.hasAlert)
      foreground: root.stateColor
      // O painel chega na Fase 3; até lá não há o que clicar.
      pressable: false
    }
  }
}
