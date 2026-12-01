import QtQuick

// Text that never reads markup. Every face-unlock label uses this.
Text {
  property bool bold: false
  textFormat: Text.PlainText
  font.family: theme.font
  font.pixelSize: theme.body
  font.bold: bold
  color: theme.fg
  FuTheme { id: theme }
}
