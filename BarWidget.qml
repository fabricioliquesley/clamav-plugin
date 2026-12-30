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
    // warning só existe a partir do Omarchy 4.6 (docs/decisoes.md D17); "nunca"
    // fica em accent para não alarmar numa instalação nova (D14).
    if (pillState === "stale") return Commons.Color.warning
    if (pillState === "never") return Commons.Color.accent
    return neutralColor
  }

  // Contrato do shell para summon/hide/toggle e para o revezamento de painéis
  // da barra (RNF-T9, docs/omarchy-api.md).
  readonly property bool opened: panelLoader.item ? panelLoader.item.opened : false
  readonly property bool popoutSwitchClosing: panelLoader.item ? panelLoader.item.popoutSwitchClosing : false

  function open() { if (panelLoader.item) panelLoader.item.open() }
  function close() { if (panelLoader.item) panelLoader.item.close() }
  function closeForPopoutSwitch() { if (panelLoader.item) panelLoader.item.closeForPopoutSwitch() }

  // Catálogos em i18n/, no idioma escolhido no Omarchy, ao vivo (docs/decisoes.md D27).
  readonly property Commons.Translations strings: Commons.Translations {
    directory: Qt.resolvedUrl("i18n")
  }

  function tr(message) {
    return Model.translate(message, strings, Commons.I18n)
  }

  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  ScanState {
    id: scanState
  }

  Loader {
    id: panelLoader
    source: Qt.resolvedUrl("Panel.qml")
    visible: false
    onLoaded: {
      item.bar = Qt.binding(function() { return root.bar })
      item.settings = Qt.binding(function() { return root.settings })
      item.anchorItem = button
      item.hostWidget = root
      item.scanState = scanState
      item.strings = root.strings
    }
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
      labelText: root.vertical ? "" : root.tr(Model.pillText(scanState.daysSinceFull, scanState.running))
      tooltipText: root.tr(Model.tooltip(scanState.daysSinceFull, scanState.running, scanState.hasAlert))
      foreground: root.stateColor
      onPressed: root.opened ? root.close() : root.open()
    }
  }
}
