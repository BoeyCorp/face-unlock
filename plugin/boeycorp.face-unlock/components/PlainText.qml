import QtQuick

// Text that never reads markup. Every face-unlock label uses this.
// Default: a row label (10 px), like Agent Hub.
Text {
  property bool bold: false
  textFormat: Text.PlainText
  font.family: theme.font
  font.pixelSize: theme.sizeRow
  font.bold: bold
  color: theme.fg
  FuTheme { id: theme }
}
