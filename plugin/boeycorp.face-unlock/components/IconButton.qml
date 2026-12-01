import QtQuick
import QtQuick.Layouts

// Agent Hub header button: 22x22, radius 3, track color, 11 px glyph.
Rectangle {
  id: btn
  property string icon: ""
  property string tooltip: ""
  signal clicked()
  FuTheme { id: t }
  radius: 3
  color: mouse.containsMouse ? t.cardHover : t.track
  Layout.preferredHeight: 22
  Layout.preferredWidth: 22
  implicitWidth: 22
  implicitHeight: 22
  PlainText { anchors.centerIn: parent; text: btn.icon; font.pixelSize: t.sizeIcon }
  MouseArea {
    id: mouse
    anchors.fill: parent
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    onClicked: btn.clicked()
  }
}
