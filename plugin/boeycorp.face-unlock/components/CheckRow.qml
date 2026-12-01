import QtQuick

// A labeled check box, like the Agent Hub settings rows.
Item {
  id: row
  property string label: ""
  property string description: ""
  property bool checked: false
  property bool busy: false
  signal toggled()

  FuTheme { id: t }
  width: parent ? parent.width : 300
  implicitHeight: Math.max(text.implicitHeight, 20) + 4
  opacity: enabled ? 1 : 0.45

  Column {
    id: text
    anchors.left: parent.left
    anchors.right: box.left
    anchors.rightMargin: 12
    anchors.verticalCenter: parent.verticalCenter
    spacing: 2
    PlainText { width: parent.width; text: row.label; wrapMode: Text.Wrap }
    PlainText {
      width: parent.width
      visible: row.description.length > 0
      text: row.description
      color: t.dim
      font.pixelSize: t.caption
      wrapMode: Text.Wrap
    }
  }

  Rectangle {
    id: box
    anchors.right: parent.right
    anchors.verticalCenter: parent.verticalCenter
    width: 18
    height: 18
    radius: 4
    color: row.checked ? t.accent : (mouse.containsMouse ? t.controlHot : t.control)
    PlainText {
      anchors.centerIn: parent
      visible: row.checked
      text: "\u{F012C}"
      color: t.accentText
      font.pixelSize: 12
    }
  }

  MouseArea {
    id: mouse
    anchors.fill: parent
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    enabled: row.enabled && !row.busy
    onClicked: row.toggled()
  }
}
