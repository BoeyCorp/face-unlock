import QtQuick
import QtQuick.Layouts
import qs.Commons
import qs.Ui

// Exclusive toggle list: each option uses Omarchy's native ToggleSwitch.
// Turning one option on selects it and automatically turns the others off.
ColumnLayout {
  id: rows
  property var choices: []        // [{ id, label }]
  property string current: ""
  property color accent: t.accent
  signal picked(string id)

  FuTheme { id: t }
  Layout.fillWidth: true
  spacing: 4
  opacity: enabled ? 1 : 0.45

  Repeater {
    model: rows.choices
    delegate: RowLayout {
      id: item
      required property var modelData
      readonly property bool selected: rows.current === modelData.id

      Layout.fillWidth: true
      Layout.minimumHeight: 24
      spacing: 10

      PlainText {
        Layout.fillWidth: true
        Layout.alignment: Qt.AlignVCenter
        text: String(item.modelData.label || "")
        color: item.selected ? t.fg : t.dim
        elide: Text.ElideRight
      }

      ToggleSwitch {
        checked: item.selected
        interactive: rows.enabled && !item.selected
        // Keep cursorRing constant so ToggleSwitch's implicit size never changes
        // when selection flips (hover ring only draws while interactive).
        cursorRing: true
        trackHeight: 18
        cursorPad: Style.space(3)
        foreground: t.fg
        accent: rows.accent
        Layout.alignment: Qt.AlignVCenter
        Layout.rightMargin: -cursorPad
        onToggled: if (!item.selected) rows.picked(item.modelData.id)
      }
    }
  }
}
