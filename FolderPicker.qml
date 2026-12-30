pragma ComponentBehavior: Bound
import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "Model.js" as Model
import "PanelModel.js" as PanelModel

// Campo de caminho e últimas pastas varridas (RF2).
Column {
  id: root

  property var folders: []
  property string home: ""
  property Commons.Translations strings: null
  property color foreground: Commons.Color.popups.text
  property string fontFamily: Style.font.family
  property string cursorFolder: ""
  readonly property bool editing: field.activeFocus

  signal chosen(string folder)
  signal cancelled()
  signal leftField()
  signal folderHovered(string folder)

  function edit() {
    field.forceActiveFocus()
    field.selectAll()
  }

  spacing: Style.spacing.labelGap

  TextField {
    id: field
    objectName: "folderField"
    width: parent.width
    placeholderText: Model.translate(Model.message("panel.folderPlaceholder"), root.strings, Commons.I18n)
    foreground: root.foreground
    font.family: root.fontFamily
    onAccepted: if (text.trim() !== "") root.chosen(PanelModel.expandPath(text, root.home))
    Keys.onEscapePressed: root.cancelled()
    Keys.onDownPressed: root.leftField()
  }

  Repeater {
    model: root.folders

    Button {
      required property string modelData
      objectName: "recentFolder"
      width: root.width
      leftAlign: true
      text: PanelModel.shortPath(modelData, root.home)
      foreground: root.foreground
      fontFamily: root.fontFamily
      hasCursor: root.cursorFolder === modelData
      onHovered: function(isHovered) { if (isHovered) root.folderHovered(modelData) }
      onClicked: root.chosen(modelData)
    }
  }
}
