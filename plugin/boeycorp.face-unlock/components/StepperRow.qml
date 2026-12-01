import QtQuick

// "−  value  +" over a fixed list of allowed values.
Item {
  id: row
  property string label: ""
  property string description: ""
  property var values: []
  property int value: 0
  property var format: function(v) { return String(v) }
  property bool busy: false
  signal changed(int value)

  FuTheme { id: t }
  width: parent ? parent.width : 300
  implicitHeight: Math.max(text.implicitHeight, 24) + 2
  opacity: enabled ? 1 : 0.45

  function indexOfValue() {
    var best = 0
    for (var i = 0; i < values.length; i++) if (values[i] <= value) best = i
    return best
  }
  function step(delta) {
    var i = Math.max(0, Math.min(values.length - 1, indexOfValue() + delta))
    if (values[i] !== value) row.changed(values[i])
  }

  Column {
    id: text
    anchors.left: parent.left
    anchors.right: stepper.left
    anchors.rightMargin: 12
    anchors.verticalCenter: parent.verticalCenter
    spacing: 2
    PlainText { width: parent.width; text: row.label; wrapMode: Text.Wrap }
    PlainText {
      width: parent.width
      visible: row.description.length > 0
      text: row.description
      color: t.dim
      font.pixelSize: t.caption
      wrapMode: Text.Wrap
    }
  }

  Row {
    id: stepper
    anchors.right: parent.right
    anchors.verticalCenter: parent.verticalCenter
    spacing: 6
    Repeater {
      model: [-1, 0, 1]
      delegate: Item {
        required property int modelData
        width: modelData === 0 ? 72 : 24
        height: 24
        PlainText {
          anchors.centerIn: parent
          text: modelData === 0 ? row.format(row.value) : (modelData < 0 ? "−" : "+")
          bold: modelData === 0
          color: modelData === 0 ? t.fg : (hit.containsMouse ? t.accent : t.dim)
          font.pixelSize: modelData === 0 ? t.body : t.subtitle
        }
        MouseArea {
          id: hit
          anchors.fill: parent
          visible: modelData !== 0
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          enabled: row.enabled && !row.busy
          onClicked: row.step(modelData)
        }
      }
    }
  }
}
