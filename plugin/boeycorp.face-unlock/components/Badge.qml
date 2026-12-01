import QtQuick

// Agent Hub badge: radius 3, tinted fill and border, 8 px bold text.
Rectangle {
  id: badge
  property string text: ""
  property color tone: t.accent
  FuTheme { id: t }
  radius: 3
  color: t.alpha(tone, 0.15)
  border.color: t.alpha(tone, 0.35)
  border.width: 1
  implicitHeight: 18
  implicitWidth: label.implicitWidth + 10
  PlainText { id: label; anchors.centerIn: parent; text: badge.text; color: badge.tone; font.pixelSize: t.sizeLabel; bold: true }
}
