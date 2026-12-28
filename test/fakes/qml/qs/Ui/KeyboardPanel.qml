import QtQuick

// Fake do KeyboardPanel: em vez de uma janela layer-shell, põe o conteúdo na
// janela do teste, criado na primeira abertura como no real.
Item {
  id: root

  property Item anchorItem: null
  property var owner: null
  property QtObject bar: null
  property bool open: false
  property Item focusTarget: null
  property int contentWidth: 0
  property int contentHeight: 0
  property Component content: null
  readonly property Item loadedContent: loader.item
  readonly property real loadedContentHeight: loader.item ? loader.item.implicitHeight : 0

  function fittedContentWidth(width) { return width }
  function fittedContentHeight(height) { return height }

  onOpenChanged: {
    if (open) loader.active = true
    if (open && focusTarget) focusTarget.forceActiveFocus()
  }

  Loader {
    id: loader
    objectName: "popup"
    parent: root.bar && root.bar.popupParent ? root.bar.popupParent : root
    active: false
    visible: root.open
    width: root.contentWidth
    height: root.contentHeight
    sourceComponent: root.content
  }
}
