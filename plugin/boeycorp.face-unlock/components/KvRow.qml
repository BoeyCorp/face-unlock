import QtQuick
import QtQuick.Layouts

// A label and a value on one line: 10 px label (dim), 10 px value.
RowLayout {
  id: row
  property string label: ""
  property string value: ""
  property color tone: t.fg
  FuTheme { id: t }
  Layout.fillWidth: true
  spacing: 8
  PlainText { text: row.label; color: t.dim }
  PlainText { Layout.fillWidth: true; horizontalAlignment: Text.AlignRight; text: row.value; color: row.tone; elide: Text.ElideMiddle }
}
