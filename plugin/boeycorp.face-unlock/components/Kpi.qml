import QtQuick

Rectangle {
  id: kpi
  property string value: ""
  property string label: ""
  property color tone: t.fg
  FuTheme { id: t }
  implicitHeight: col.implicitHeight + 18
  radius: 8
  color: t.card2
  Column {
    id: col
    anchors.centerIn: parent
    width: parent.width - 8
    spacing: 2
    PlainText { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: kpi.value; bold: true; color: kpi.tone; font.pixelSize: t.heading; elide: Text.ElideRight }
    PlainText { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: kpi.label; color: t.dim; font.pixelSize: t.caption; elide: Text.ElideRight }
  }
}
