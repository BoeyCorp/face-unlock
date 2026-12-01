import QtQuick

// A section card: title, optional tag, optional description, then content.
Rectangle {
  id: card
  property string title: ""
  property string description: ""
  property string tag: ""          // "sudo" or "off by default"
  property bool danger: false
  default property alias content: body.data

  FuTheme { id: t }
  implicitHeight: col.implicitHeight + 28
  radius: t.radius
  color: t.card
  border.width: danger ? 1 : 0
  border.color: Qt.rgba(t.urgent.r, t.urgent.g, t.urgent.b, 0.55)

  Column {
    id: col
    x: 16
    y: 14
    width: card.width - 32
    spacing: 10

    Row {
      visible: card.title.length > 0
      spacing: 8
      PlainText { text: card.title; bold: true; font.pixelSize: t.subtitle; anchors.verticalCenter: parent.verticalCenter }
      Tag { text: card.tag; visible: card.tag.length > 0; anchors.verticalCenter: parent.verticalCenter }
    }
    PlainText {
      width: parent.width
      visible: card.description.length > 0
      text: card.description
      color: t.dim
      font.pixelSize: t.caption
      wrapMode: Text.Wrap
    }
    Column {
      id: body
      width: parent.width
      spacing: 10
    }
  }
}
