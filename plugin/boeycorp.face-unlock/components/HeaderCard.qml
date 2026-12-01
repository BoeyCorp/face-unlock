import QtQuick

// The top card: a title, a status line, and icon buttons on the right.
Rectangle {
  id: header
  property string title: ""
  property string subtitle: ""
  property color subtitleColor: t.dim
  default property alias buttons: buttonRow.data

  FuTheme { id: t }
  implicitHeight: 66
  radius: t.radius
  color: t.card

  Column {
    anchors.left: parent.left
    anchors.leftMargin: 16
    anchors.right: buttonRow.left
    anchors.rightMargin: 12
    anchors.verticalCenter: parent.verticalCenter
    spacing: 3
    PlainText { width: parent.width; text: header.title; bold: true; font.pixelSize: t.heading; elide: Text.ElideRight }
    PlainText { width: parent.width; text: header.subtitle; color: header.subtitleColor; font.pixelSize: t.caption; elide: Text.ElideRight }
  }

  Row {
    id: buttonRow
    anchors.right: parent.right
    anchors.rightMargin: 14
    anchors.verticalCenter: parent.verticalCenter
    spacing: 6
  }
}
