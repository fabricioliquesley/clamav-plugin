import QtQuick

// Mesma superfície do Button do Omarchy 4.6 usada pelo plugin.
Item {
  property string text: ""
  property bool bordered: false
  property bool leftAlign: false
  property bool selected: false
  property bool hasCursor: false
  property color foreground
  property string fontFamily: ""

  signal clicked()
  signal hovered(bool isHovered)

  implicitWidth: 100
  implicitHeight: 28
}
