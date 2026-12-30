pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "Model.js" as Model
import "PanelModel.js" as PanelModel

// Painel da pílula: alerta, estado, ações e histórico (RF5). Só apresenta o
// estado e chama o bin/clamav-scan; o BarWidget.qml injeta as propriedades.
Panel {
  id: root
  manageIpc: false

  property Item anchorItem: null
  // A barra conhece o widget, não este painel (docs/omarchy-api.md).
  property var hostWidget: null
  property ScanState scanState: null
  property Commons.Translations strings: null

  readonly property string home: Quickshell.env("HOME")
  readonly property bool scanning: scanState ? scanState.running : false
  readonly property var currentScan: scanState ? Model.parseObject(scanState.current.text) : null
  readonly property var scans: scanState ? scanState.scans : []
  readonly property var folders: PanelModel.recentFolders(scans)
  readonly property bool hasAlert: scanState ? scanState.hasAlert : false

  readonly property color foreground: Commons.Color.popups.text
  readonly property color urgent: Commons.Color.urgent
  readonly property string fontFamily: bar ? bar.fontFamily : Style.font.family

  property date now: new Date()
  property bool choosingFolder: false
  property var warnings: []
  // Mensagem de PanelModel.errorMessage(), ou null sem erro.
  property var actionError: null

  // Alvos do teclado, na ordem da tela; "folder:<caminho>" é uma pasta recente.
  property string cursor: ""
  readonly property var targets: (hasAlert ? ["ack"] : [])
    .concat(scanning ? ["cancel"] : ["full", "choose"])
    .concat(choosingFolder && !scanning ? folders.map(function(folder) { return "folder:" + folder }) : [])

  function tr(message) {
    return Model.translate(message, strings, Commons.I18n)
  }

  function t(key) {
    return tr(Model.message(key))
  }

  function open() {
    now = new Date()
    cursor = ""
    actionError = null
    dependencies.start(["check"])
    controller.show()
  }

  function close() {
    choosingFolder = false
    controller.hide()
  }

  function runAction(args) {
    actionError = null
    action.start(args)
  }

  function chooseFolder() {
    choosingFolder = true
    Qt.callLater(function() { if (popup.loadedContent) popup.loadedContent.folderPicker.edit() })
  }

  function stopChoosing() {
    choosingFolder = false
    if (popup.loadedContent) popup.loadedContent.forceActiveFocus()
  }

  function activate(target) {
    if (target === "ack") runAction(["ack"])
    else if (target === "cancel") runAction(["cancel"])
    else if (target === "full") runAction(PanelModel.fullScanArgs(setting("exclusions", ".cache, .local/share/Trash, .local/share/Steam, node_modules")))
    else if (target === "choose") chooseFolder()
    else if (target.indexOf("folder:") === 0) runAction(["folder", target.slice(7)])
  }

  Wrapper {
    id: action
    onFinished: function(exitCode, output, errorOutput) {
      if (exitCode === 0) root.stopChoosing()
      else root.actionError = PanelModel.errorMessage(errorOutput, exitCode)
    }
  }

  Wrapper {
    id: dependencies
    onFinished: function(exitCode, output) { root.warnings = PanelModel.dependencyWarnings(output) }
  }

  Timer {
    interval: 1000
    repeat: true
    triggeredOnStart: true
    running: root.opened && root.scanning
    onTriggered: root.now = new Date()
  }

  KeyboardPanel {
    id: popup
    anchorItem: root.anchorItem
    owner: root.hostWidget || root
    bar: root.bar
    open: root.opened
    focusTarget: popup.loadedContent
    contentWidth: popup.fittedContentWidth(Style.space(420))
    contentHeight: popup.fittedContentHeight(popup.loadedContentHeight)

    content: PanelKeyCatcher {
      id: keys
      property alias folderPicker: folderPicker
      anchors.fill: parent
      implicitHeight: column.implicitHeight
      // Com o campo em edição, as teclas são dele.
      blocked: folderPicker.editing
      onCloseRequested: root.close()
      onMoveRequested: function(dx, dy) { root.cursor = PanelModel.moveCursor(root.targets, root.cursor, dx || dy) }
      onActivateRequested: if (root.targets.indexOf(root.cursor) !== -1) root.activate(root.cursor)
      onTabRequested: function(direction) {
        if (root.bar) root.bar.switchPanelFrom(root.hostWidget || root, direction)
      }

      component Message: Text {
        width: parent.width
        textFormat: Text.PlainText
        color: root.foreground
        font.family: root.fontFamily
        font.pixelSize: Style.font.bodySmall
        wrapMode: Text.WordWrap
      }

      component ActionButton: Button {
        required property string target
        objectName: target
        bordered: true
        foreground: root.foreground
        fontFamily: root.fontFamily
        hasCursor: root.cursor === target
        onHovered: function(isHovered) { if (isHovered) root.cursor = target }
        onClicked: root.activate(target)
      }

      Flickable {
        anchors.fill: parent
        contentWidth: width
        contentHeight: column.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        interactive: contentHeight > height

        Column {
          id: column
          width: parent.width
          spacing: Style.spacing.panelGap

          AlertBanner {
            objectName: "alert"
            visible: root.hasAlert
            width: parent.width
            summary: PanelModel.alertSummary(root.scanState ? root.scanState.alert.text : "")
            home: root.home
            strings: root.strings
            fontFamily: root.fontFamily
            hasCursor: root.cursor === "ack"
            onHovered: root.cursor = "ack"
            onAcknowledged: root.activate("ack")
          }

          PanelHero {
            objectName: "hero"
            foreground: root.foreground
            fontFamily: root.fontFamily
            title: root.scanning
              ? root.tr(Model.message("hero.scanning", [PanelModel.shortPath(root.currentScan ? root.currentScan.target : "", root.home)]))
              : root.tr(Model.heroTitle(root.scanState ? root.scanState.daysSinceFull : -1))
            meta: root.scanning ? PanelModel.elapsed(root.currentScan ? root.currentScan.started : "", root.now) : "ClamAV" // i18n: ignore
            iconComponent: Text {
              textFormat: Text.PlainText
              text: Model.pillIcon(root.scanning ? "scanning" : "fresh")
              color: root.foreground
              font.family: root.fontFamily
              font.pixelSize: Style.font.display
            }
          }

          Repeater {
            model: root.warnings

            Message {
              required property var modelData
              objectName: "warning"
              text: root.tr(modelData)
              opacity: 0.8
            }
          }

          Row {
            spacing: Style.spacing.controlGap

            ActionButton { target: "full"; text: root.t("panel.fullScan"); visible: !root.scanning }
            ActionButton { target: "choose"; text: root.t("panel.scanFolder"); visible: !root.scanning; selected: root.choosingFolder }
            ActionButton { target: "cancel"; text: root.t("panel.cancel"); visible: root.scanning }
          }

          Message {
            objectName: "actionError"
            visible: root.actionError !== null
            text: root.tr(root.actionError)
            color: root.urgent
          }

          FolderPicker {
            id: folderPicker
            visible: root.choosingFolder && !root.scanning
            width: parent.width
            folders: root.folders
            home: root.home
            strings: root.strings
            foreground: root.foreground
            fontFamily: root.fontFamily
            cursorFolder: root.cursor.indexOf("folder:") === 0 ? root.cursor.slice(7) : ""
            onChosen: function(folder) { root.activate("folder:" + folder) }
            onCancelled: root.stopChoosing()
            onLeftField: {
              keys.forceActiveFocus()
              if (root.folders.length > 0) root.cursor = "folder:" + root.folders[0]
            }
            onFolderHovered: function(folder) { root.cursor = "folder:" + folder }
          }

          PanelSeparator { foreground: root.foreground }

          PanelSectionHeader {
            text: root.t("panel.recentScans")
            foreground: root.foreground
            fontFamily: root.fontFamily
          }

          Message {
            objectName: "emptyHistory"
            visible: root.scans.length === 0
            text: root.t("panel.noScans")
            opacity: 0.6
          }

          Column {
            width: parent.width
            spacing: Style.spacing.rowGap

            Repeater {
              model: PanelModel.recentScans(root.scans)

              HistoryRow {
                required property var modelData
                objectName: "historyRow"
                scan: modelData
                width: parent.width
                home: root.home
                strings: root.strings
                fontFamily: root.fontFamily
              }
            }
          }
        }
      }
    }
  }
}
