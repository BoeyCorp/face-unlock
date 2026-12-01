import QtQuick

Flow {
  id: flow
  property var items: []
  property int selected: -1
  signal picked(int index)
  FuTheme { id: t }
  width: parent ? parent.width : 300
  spacing: 6
  Repeater {
    model: flow.items
    delegate: Rectangle {
      required property var modelData
      required property int index
      width: label.implicitWidth + 20
      height: label.implicitHeight + 8
      radius: height / 2
      color: mouse.containsMouse ? t.card2 : "transparent"
      border.width: 1
      border.color: index === flow.selected ? t.accent : t.control
      PlainText { id: label; anchors.centerIn: parent; text: modelData; color: index === flow.selected ? t.accent : t.fg; font.pixelSize: t.caption }
      MouseArea { id: mouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: flow.picked(index) }
    }
  }
}
