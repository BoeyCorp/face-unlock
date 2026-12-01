import QtQuick
import QtQuick.Layouts
import qs.Ui

// One alert line: a colored glyph, the text, and one action button.
RowLayout {
  id: alert
  property string icon: ""
  property color tone: t.warning
  property string text: ""
  property string action: ""
  signal activated()
  FuTheme { id: t }
  Layout.fillWidth: true
  spacing: 6
  PlainText { text: alert.icon; color: alert.tone; font.pixelSize: t.sizeIcon }
  PlainText { Layout.fillWidth: true; text: alert.text; wrapMode: Text.WordWrap }
  Button { text: alert.action; fontFamily: t.font; fontSize: t.sizeRow; onClicked: alert.activated() }
}
