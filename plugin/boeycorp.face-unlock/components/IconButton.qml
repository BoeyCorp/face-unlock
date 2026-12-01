import QtQuick

Rectangle {
  id: btn
  property string icon: ""
  signal clicked()
  FuTheme { id: t }
  width: 32
  height: 32
  radius: t.smallRadius
  color: mouse.containsMouse ? t.controlHot : t.control
  PlainText { anchors.centerIn: parent; text: btn.icon; font.pixelSize: t.subtitle }
  MouseArea {
    id: mouse
    anchors.fill: parent
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    onClicked: btn.clicked()
  }
}
