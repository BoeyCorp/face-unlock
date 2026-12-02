import QtQuick
import QtQuick.Layouts
import qs.Commons
import qs.Ui

// Exclusive toggle list: each option uses Omarchy's native ToggleSwitch.
// Turning one option on selects it and automatically turns the others off.
// Backed by a stable ListModel so background status refreshes never destroy
// and recreate delegates (preventing flicker and preserving knob animations).
ColumnLayout {
  id: rows
  property var choices: []        // [{ id, label }]
  property string current: ""
  property bool busy: false
  property color accent: t.accent
  signal picked(string id)

  property string _pending: ""
  readonly property string effectiveCurrent: _pending !== "" ? _pending : current

  FuTheme { id: t }
  Layout.fillWidth: true
  spacing: 4
  opacity: enabled ? 1 : 0.45

  ListModel { id: choiceModel }

  function syncModel() {
    var list = choices || []
    var same = choiceModel.count === list.length
    if (same) {
      for (var i = 0; i < list.length; i++) {
        var cur = choiceModel.get(i)
        if (cur.choiceId !== String(list[i].id) || cur.choiceLabel !== String(list[i].label)) {
          same = false
          break
        }
      }
    }
    if (same) return
    choiceModel.clear()
    for (var j = 0; j < list.length; j++) {
      choiceModel.append({ choiceId: String(list[j].id), choiceLabel: String(list[j].label) })
    }
  }

  onChoicesChanged: syncModel()
  Component.onCompleted: syncModel()
  onCurrentChanged: { _pending = ""; pendingReset.stop() }

  // Safety fallback: if a config write fails and `current` never updates,
  // revert the optimistic switch state cleanly.
  Timer {
    id: pendingReset
    interval: 1500
    onTriggered: rows._pending = ""
  }

  Repeater {
    model: choiceModel
    delegate: RowLayout {
      id: item
      required property string choiceId
      required property string choiceLabel
      readonly property bool selected: rows.effectiveCurrent === choiceId

      Layout.fillWidth: true
      Layout.minimumHeight: 24
      spacing: 10

      PlainText {
        Layout.fillWidth: true
        Layout.alignment: Qt.AlignVCenter
        text: item.choiceLabel
        color: item.selected ? t.fg : t.dim
        elide: Text.ElideRight
      }

      ToggleSwitch {
        checked: item.selected
        busy: rows.busy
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
        onToggled: {
          if (!item.selected && !rows.busy) {
            rows._pending = item.choiceId
            pendingReset.restart()
            rows.picked(item.choiceId)
          }
        }
      }
    }
  }
}
