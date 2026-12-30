pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import qs.Commons
import qs.Commons as Commons
import "Model.js" as Model
import "PanelModel.js" as PanelModel

// Uma varredura do histórico: alvo, tipo, data, duração, arquivos e status (RF5).
RowLayout {
  id: root

  required property var scan
  property string home: ""
  property Commons.Translations strings: null
  property color foreground: Commons.Color.popups.text
  property color urgent: Commons.Color.urgent
  property string fontFamily: Style.font.family

  readonly property bool failed: scan.status === "infected" || scan.status === "error"
  readonly property string details: [
    tr(Model.message(scan.type === "full" ? "history.full" : "history.folder")),
    PanelModel.formatStarted(scan.started, Commons.I18n.formatLocale),
    tr(PanelModel.formatDuration(scan.duration)),
    tr(PanelModel.formatFiles(scan.files))
  ].filter(function(part) { return part !== "" }).join(" · ")

  function tr(message) {
    return Model.translate(message, strings, Commons.I18n)
  }

  spacing: Style.spacing.rowGap

  component Label: Text {
    textFormat: Text.PlainText
    color: root.foreground
    font.family: root.fontFamily
    font.pixelSize: Style.font.bodySmall
  }

  Label {
    text: PanelModel.statusIcon(root.scan.status)
    color: root.failed ? root.urgent : root.foreground
    font.pixelSize: Style.font.icon
  }

  ColumnLayout {
    Layout.fillWidth: true
    spacing: 0

    Label {
      Layout.fillWidth: true
      text: PanelModel.shortPath(root.scan.target, root.home)
      elide: Text.ElideMiddle
    }

    Label {
      Layout.fillWidth: true
      text: root.details
      opacity: 0.6
      font.pixelSize: Style.font.caption
      elide: Text.ElideRight
    }
  }

  Label {
    objectName: "status"
    text: root.tr(PanelModel.statusLabel(root.scan.status, root.scan.infected))
    color: root.failed ? root.urgent : root.foreground
  }
}
