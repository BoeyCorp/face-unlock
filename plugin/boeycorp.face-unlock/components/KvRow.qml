import QtQuick

Item {
  id: row
  property string label: ""
  property string value: ""
  property color tone: t.fg
  FuTheme { id: t }
  width: parent ? parent.width : 300
  implicitHeight: Math.max(l.implicitHeight, v.implicitHeight)
  PlainText { id: l; anchors.left: parent.left; text: row.label; color: t.dim; width: Math.min(implicitWidth, parent.width * 0.4) }
  PlainText {
    id: v
    anchors.right: parent.right
    width: parent.width - l.width - 12
    horizontalAlignment: Text.AlignRight
    text: row.value
    color: row.tone
    font.pixelSize: t.caption + 1
    elide: Text.ElideMiddle
  }
}
