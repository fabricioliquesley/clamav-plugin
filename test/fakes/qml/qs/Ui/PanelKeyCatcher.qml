import QtQuick

// Mesmos sinais do PanelKeyCatcher, só com as teclas que os testes usam.
Item {
  id: root

  property bool blocked: false

  signal moveRequested(int dx, int dy)
  signal activateRequested(int modifiers)
  signal closeRequested()
  signal tabRequested(int direction)

  focus: true
  Keys.priority: Keys.BeforeItem
  Keys.onPressed: function(event) {
    if (blocked) return
    event.accepted = true
    if (event.key === Qt.Key_Escape) closeRequested()
    else if (event.key === Qt.Key_Tab) tabRequested(1)
    else if (event.key === Qt.Key_Down) moveRequested(0, 1)
    else if (event.key === Qt.Key_Up) moveRequested(0, -1)
    else if (event.key === Qt.Key_Return) activateRequested(event.modifiers)
    else event.accepted = false
  }
}
