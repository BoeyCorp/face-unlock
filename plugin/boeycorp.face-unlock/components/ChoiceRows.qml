import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

// Agent Hub ChoiceRows: radio buttons with 10 px labels, spacing 4.
ColumnLayout {
  id: rows
  property var choices: []        // [{ id, label }]
  property string current: ""
  signal picked(string id)
  Layout.fillWidth: true
  spacing: 4
  opacity: enabled ? 1 : 0.45
  Repeater {
    model: rows.choices
    delegate: RowLayout {
      required property var modelData
      Layout.fillWidth: true
      spacing: 6
      RadioButton {
        checked: rows.current === modelData.id
        enabled: rows.enabled
        onToggled: { checked = Qt.binding(function() { return rows.current === modelData.id }); rows.picked(modelData.id) }
      }
      PlainText { text: modelData.label; Layout.fillWidth: true }
    }
  }
}
