pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import qs.Commons
import qs.Commons as Commons
import "PanelModel.js" as PanelModel

// Uma varredura do histórico: alvo, tipo, data, duração, arquivos e status (RF5).
RowLayout {
  id: root

  required property var scan
  property string home: ""
  property color foreground: Commons.Color.popups.text
  property color urgent: Commons.Color.urgent
  property string fontFamily: Style.font.family

  readonly property bool failed: scan.status === "infected" || scan.status === "error"
  readonly property string details: [
    scan.type === "full" ? "Completa" : "Pasta",
    Qt.formatDateTime(new Date(scan.started), "dd/MM HH:mm"),
    PanelModel.formatDuration(scan.duration),
    PanelModel.formatFiles(scan.files)
  ].filter(function(part) { return part !== "" }).join(" · ")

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
    text: PanelModel.statusLabel(root.scan.status, root.scan.infected)
    color: root.failed ? root.urgent : root.foreground
  }
}
