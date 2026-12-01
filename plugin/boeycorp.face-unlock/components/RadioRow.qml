import QtQuick

Column {
  id: group
  property var options: []
  property int selected: -1
  signal picked(int index)
  FuTheme { id: t }
  width: parent ? parent.width : 300
  spacing: 9
  Repeater {
    model: group.options
    delegate: Item {
      required property var modelData
      required property int index
      width: group.width
      height: 20
      opacity: group.enabled ? 1 : 0.45
      Rectangle {
        id: dot
        width: 16; height: 16; radius: 8
        anchors.verticalCenter: parent.verticalCenter
        x: 4
        color: index === group.selected ? t.accent : t.control
        border.width: index === group.selected ? 4 : 0
        border.color: t.control
      }
      PlainText { anchors.left: dot.right; anchors.leftMargin: 12; anchors.verticalCenter: parent.verticalCenter; text: modelData }
      MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        enabled: group.enabled
        onClicked: group.picked(index)
      }
    }
  }
}
