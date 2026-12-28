import QtQuick
import qs.Commons as Commons

// Mesma superfície do BarIconButton do Omarchy 4.6 usada pelo plugin.
Item {
  property var bar: null
  property string text: ""
  property string labelText: ""
  property string tooltipText: ""
  property color foreground: bar ? bar.barForeground : Commons.Color.foreground
  property bool pressable: true

  signal pressed(int button)

  implicitWidth: 27
  implicitHeight: 26
}
