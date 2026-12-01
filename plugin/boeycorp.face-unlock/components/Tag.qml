import QtQuick

Rectangle {
  id: tag
  property string text: ""
  FuTheme { id: t }
  readonly property color tone: text === "sudo" ? t.warning : t.dim
  implicitWidth: label.implicitWidth + 10
  implicitHeight: label.implicitHeight + 2
  radius: 5
  color: "transparent"
  border.width: 1
  border.color: Qt.rgba(tone.r, tone.g, tone.b, 0.55)
  PlainText { id: label; anchors.centerIn: parent; text: tag.text; color: tag.tone; font.pixelSize: Math.round(t.caption * 0.85) }
}
