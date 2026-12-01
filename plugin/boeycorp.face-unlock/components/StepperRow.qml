import QtQuick
import QtQuick.Layouts
import qs.Ui

// Agent Hub StepperRow: 10 px label, "−" and "+" buttons, value 10 bold, 38 wide.
// It steps through a fixed list of allowed values.
RowLayout {
  id: stepper
  property string label: ""
  property var values: []
  property int value: 0
  property var format: function(v) { return String(v) }
  property bool busy: false
  signal changed(int value)
  FuTheme { id: t }
  Layout.fillWidth: true
  spacing: 6
  opacity: enabled ? 1 : 0.45

  function indexOfValue() {
    var best = 0
    for (var i = 0; i < values.length; i++) if (values[i] <= value) best = i
    return best
  }
  function step(delta) {
    var i = Math.max(0, Math.min(values.length - 1, indexOfValue() + delta))
    if (values[i] !== value) stepper.changed(values[i])
  }

  PlainText { text: stepper.label; Layout.fillWidth: true; wrapMode: Text.WordWrap }
  Button { text: "−"; fontFamily: t.font; fontSize: t.sizeRow; enabled: stepper.enabled && !stepper.busy; onClicked: stepper.step(-1) }
  PlainText {
    text: stepper.format(stepper.value)
    bold: true
    horizontalAlignment: Text.AlignHCenter
    Layout.preferredWidth: 46
  }
  Button { text: "+"; fontFamily: t.font; fontSize: t.sizeRow; enabled: stepper.enabled && !stepper.busy; onClicked: stepper.step(1) }
}
