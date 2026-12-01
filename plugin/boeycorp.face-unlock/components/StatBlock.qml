import QtQuick
import QtQuick.Layouts

// Agent Hub StatBlock: 46 high, radius 4, track fill; value 13 bold, label 8.
Rectangle {
  id: stat
  property string label: ""
  property string value: ""
  property color valColor: t.fg
  FuTheme { id: t }
  Layout.fillWidth: true
  Layout.preferredWidth: 1
  Layout.minimumWidth: 0
  implicitHeight: 46
  radius: 4
  color: t.track
  clip: true
  ColumnLayout {
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.verticalCenter: parent.verticalCenter
    anchors.leftMargin: 4
    anchors.rightMargin: 4
    spacing: 2
    PlainText { Layout.fillWidth: true; horizontalAlignment: Text.AlignHCenter; text: stat.value; color: stat.valColor; bold: true; font.pixelSize: t.sizeStat; elide: Text.ElideRight }
    PlainText { Layout.fillWidth: true; horizontalAlignment: Text.AlignHCenter; text: stat.label; color: t.dim; font.pixelSize: t.sizeLabel; elide: Text.ElideRight }
  }
}
