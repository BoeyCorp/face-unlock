import QtQuick
import QtQuick.Layouts
import qs.Commons
import qs.Ui

// Labeled toggle row using Omarchy's native ToggleSwitch so boolean settings
// match built-in Omarchy panels (power, network, bluetooth, audio).
ColumnLayout {
  id: row
  property string label: ""
  property string note: ""
  property bool checked: false
  property bool busy: false
  signal toggled()

  FuTheme { id: t }
  Layout.fillWidth: true
  spacing: 2
  opacity: enabled ? 1 : 0.45

  RowLayout {
    Layout.fillWidth: true
    spacing: 10

    ColumnLayout {
      Layout.fillWidth: true
      spacing: 2

      PlainText {
        text: row.label
        Layout.fillWidth: true
        wrapMode: Text.WordWrap
      }

      PlainText {
        visible: row.note !== ""
        Layout.fillWidth: true
        text: row.note
        color: t.dim
        font.pixelSize: t.sizeNote
        wrapMode: Text.WordWrap
      }
    }

    ToggleSwitch {
      id: sw
      checked: row.checked
      busy: row.busy
      interactive: row.enabled
      cursorRing: row.enabled
      trackHeight: 18
      cursorPad: Style.space(3)
      foreground: t.fg
      accent: t.accent
      Layout.alignment: Qt.AlignVCenter
      Layout.rightMargin: -cursorPad
      onToggled: row.toggled()
    }
  }
}
