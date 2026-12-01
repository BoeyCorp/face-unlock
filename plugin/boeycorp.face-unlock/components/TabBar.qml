import QtQuick
import QtQuick.Layouts
import qs.Commons

// Agent Hub tab bar: height 28, track fill, outline, radius 4; tabs radius 3.
// Item 1: each tab shows its area color dot and uses its area color when selected.
Rectangle {
  id: bar
  property var tabs: []          // [{ id, label, color }]
  property string current: ""
  signal picked(string id)

  FuTheme { id: t }
  Layout.fillWidth: true
  Layout.preferredHeight: 28
  implicitHeight: 28
  color: t.track
  radius: 4
  border.color: t.outline
  border.width: 1

  RowLayout {
    anchors.fill: parent
    anchors.margins: 2
    spacing: 2
    Repeater {
      model: bar.tabs
      delegate: Rectangle {
        required property var modelData
        readonly property bool isSelected: bar.current === modelData.id
        readonly property color tabColor: modelData.color !== undefined ? modelData.color : t.accent
        Layout.fillWidth: true
        Layout.fillHeight: true
        radius: 3
        color: isSelected ? tabColor : (tabMouse.containsMouse ? t.cardHover : "transparent")
        Behavior on color { ColorAnimation { duration: Style.duration(120) } }

        Row {
          anchors.centerIn: parent
          spacing: 4
          PlainText {
            text: "●"
            font.pixelSize: t.sizeRow
            color: parent.parent.isSelected ? t.selectedText : parent.parent.tabColor
          }
          PlainText {
            text: modelData.label
            bold: parent.parent.isSelected
            color: parent.parent.isSelected ? t.selectedText : (tabMouse.containsMouse ? t.fg : t.dim)
          }
        }

        MouseArea {
          id: tabMouse
          anchors.fill: parent
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onClicked: bar.picked(modelData.id)
        }
      }
    }
  }
}
