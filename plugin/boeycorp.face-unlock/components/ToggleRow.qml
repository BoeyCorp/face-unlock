import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

// Agent Hub ToggleRow: a 10 px label and a check box. An optional 9 px note.
ColumnLayout {
  id: row
  property string label: ""
  property string note: ""
  property bool checked: false
  property bool busy: false
  signal toggled()
  FuTheme { id: t }
  Layout.fillWidth: true
  spacing: 0
  opacity: enabled ? 1 : 0.45
  RowLayout {
    Layout.fillWidth: true
    PlainText { text: row.label; Layout.fillWidth: true; wrapMode: Text.WordWrap }
    CheckBox {
      checked: row.checked
      enabled: row.enabled && !row.busy
      onToggled: { checked = Qt.binding(function() { return row.checked }); row.toggled() }
    }
  }
  PlainText {
    visible: row.note !== ""
    Layout.fillWidth: true
    Layout.topMargin: -4
    text: row.note
    color: t.dim
    font.pixelSize: t.sizeNote
    wrapMode: Text.WordWrap
  }
}
