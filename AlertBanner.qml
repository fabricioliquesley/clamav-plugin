pragma ComponentBehavior: Bound
import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "Model.js" as Model
import "PanelModel.js" as PanelModel

// Alerta de infecção: fica até o "Marcar como revisado" (RF8). Só lista os
// arquivos, sem remover nada (RF9).
BorderSurface {
  id: root

  property var summary: ({ paths: [], logs: [] })
  property string home: ""
  property Commons.Translations strings: null
  property color foreground: Commons.Color.popups.text
  property color urgent: Commons.Color.urgent
  property string fontFamily: Style.font.family
  property bool hasCursor: false

  readonly property int maxPaths: 5
  readonly property int hiddenPaths: Math.max(0, summary.paths.length - maxPaths)

  function tr(message) {
    return Model.translate(message, strings, Commons.I18n)
  }

  signal acknowledged()
  signal hovered()

  implicitHeight: column.implicitHeight + Style.spacing.popupPadding * 2
  color: Commons.Util.alpha(urgent, Style.normalFillAlpha)
  borderSpec: Border.flat(urgent, Math.max(1, Style.normalBorderWidth))
  radius: Style.cornerRadius

  component Line: Text {
    width: parent.width
    textFormat: Text.PlainText
    color: root.foreground
    font.family: root.fontFamily
    font.pixelSize: Style.font.bodySmall
    elide: Text.ElideMiddle
  }

  Column {
    id: column
    anchors.fill: parent
    anchors.margins: Style.spacing.popupPadding
    spacing: Style.spacing.labelGap

    Line {
      objectName: "alertTitle"
      text: PanelModel.statusIcon("infected") + "  " + root.tr(PanelModel.alertTitle(root.summary.paths.length))
      color: root.urgent
      font.pixelSize: Style.font.title
      font.bold: true
    }

    Repeater {
      model: root.summary.paths.slice(0, root.maxPaths)

      Line {
        required property string modelData
        text: PanelModel.shortPath(modelData, root.home)
      }
    }

    Line {
      objectName: "alertHidden"
      visible: root.hiddenPaths > 0
      text: root.tr(Model.message("alert.more", [root.hiddenPaths]))
    }

    Line {
      visible: root.summary.logs.length > 0
      text: root.tr(Model.message("alert.log", [PanelModel.shortPath(root.summary.logs[root.summary.logs.length - 1], root.home)]))
      opacity: 0.6
    }

    Button {
      objectName: "ack"
      text: root.tr(Model.message("alert.markReviewed"))
      bordered: true
      foreground: root.foreground
      fontFamily: root.fontFamily
      hasCursor: root.hasCursor
      onHovered: function(isHovered) { if (isHovered) root.hovered() }
      onClicked: root.acknowledged()
    }
  }
}
