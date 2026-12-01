import QtQuick
import QtQuick.Layouts

// Agent Hub tab bar: height 28, track fill, outline, radius 4; tabs radius 3,
// the selected tab in the accent color with white bold 10 px text.
Rectangle {
  id: bar
  property var tabs: []          // [{ id, label }]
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
        Layout.fillWidth: true
        Layout.fillHeight: true
        radius: 3
        color: isSelected ? t.accent : (tabMouse.containsMouse ? t.cardHover : "transparent")
        Behavior on color { ColorAnimation { duration: 120 } }
        PlainText {
          anchors.centerIn: parent
          text: modelData.label
          bold: parent.isSelected
          color: parent.isSelected ? t.selectedText : (tabMouse.containsMouse ? t.fg : t.dim)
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
