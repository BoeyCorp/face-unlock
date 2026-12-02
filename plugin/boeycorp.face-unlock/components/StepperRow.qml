import QtQuick
import QtQuick.Layouts
import qs.Commons
import qs.Ui

// Stepped value row styled with Omarchy's native BorderSurface and Style tokens:
// a bordered segmented pill/box with clear − / value / + segments, hover/press
// feedback, and disabled styling at the min/max bounds.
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
  spacing: 10
  opacity: enabled ? 1 : 0.45

  readonly property int currentIndex: indexOfValue()
  readonly property bool canDec: enabled && !busy && currentIndex > 0
  readonly property bool canInc: enabled && !busy && values.length > 0 && currentIndex < values.length - 1
  readonly property real corner: Style.cornerRadius > 0 ? Math.min(Style.cornerRadius, 6) : 0

  function indexOfValue() {
    var best = 0
    for (var i = 0; i < values.length; i++) if (values[i] <= value) best = i
    return best
  }
  function step(delta) {
    if (values.length === 0) return
    var i = Math.max(0, Math.min(values.length - 1, indexOfValue() + delta))
    if (values[i] !== value) stepper.changed(values[i])
  }

  PlainText {
    text: stepper.label
    Layout.fillWidth: true
    wrapMode: Text.WordWrap
  }

  BorderSurface {
    id: box
    readonly property bool hot: decMouse.containsMouse || incMouse.containsMouse
    radius: stepper.corner
    color: Style.normalFillFor(t.fg, t.accent)
    borderSpec: Border.controlSpec(hot ? "hover-cursor" : "normal", t.fg, t.accent)
    implicitWidth: ctrlRow.implicitWidth + borderLeft + borderRight
    implicitHeight: 24 + borderTop + borderBottom
    Layout.alignment: Qt.AlignVCenter

    Behavior on color { ColorAnimation { duration: Style.duration(120) } }

    Row {
      id: ctrlRow
      anchors.centerIn: parent
      height: 24

      // Decrement (−)
      Rectangle {
        width: 24
        height: parent.height
        radius: Math.max(0, stepper.corner - 1)
        color: !stepper.canDec ? "transparent"
          : decMouse.pressed ? Style.pressedFillFor(t.fg, t.accent)
          : decMouse.containsMouse ? Style.hoverFillFor(t.fg, t.accent)
          : "transparent"

        Behavior on color { ColorAnimation { duration: Style.duration(100) } }

        PlainText {
          anchors.centerIn: parent
          text: "−"
          bold: true
          font.pixelSize: t.sizeRow + 2
          color: stepper.canDec
            ? (decMouse.containsMouse ? t.accent : t.fg)
            : t.dim
          opacity: stepper.canDec ? 1 : 0.45
        }

        MouseArea {
          id: decMouse
          anchors.fill: parent
          hoverEnabled: true
          enabled: stepper.canDec
          cursorShape: stepper.canDec ? Qt.PointingHandCursor : Qt.ArrowCursor
          onClicked: stepper.step(-1)
        }
      }

      // Subtle divider
      Rectangle {
        width: 1
        height: parent.height - 8
        anchors.verticalCenter: parent.verticalCenter
        color: t.outline
      }

      // Current value
      Item {
        width: Math.max(60, valText.implicitWidth + 14)
        height: parent.height

        PlainText {
          id: valText
          anchors.centerIn: parent
          text: stepper.format(stepper.value)
          bold: true
          font.pixelSize: t.sizeRow
          color: t.fg
        }
      }

      // Subtle divider
      Rectangle {
        width: 1
        height: parent.height - 8
        anchors.verticalCenter: parent.verticalCenter
        color: t.outline
      }

      // Increment (+)
      Rectangle {
        width: 24
        height: parent.height
        radius: Math.max(0, stepper.corner - 1)
        color: !stepper.canInc ? "transparent"
          : incMouse.pressed ? Style.pressedFillFor(t.fg, t.accent)
          : incMouse.containsMouse ? Style.hoverFillFor(t.fg, t.accent)
          : "transparent"

        Behavior on color { ColorAnimation { duration: Style.duration(100) } }

        PlainText {
          anchors.centerIn: parent
          text: "+"
          bold: true
          font.pixelSize: t.sizeRow + 2
          color: stepper.canInc
            ? (incMouse.containsMouse ? t.accent : t.fg)
            : t.dim
          opacity: stepper.canInc ? 1 : 0.45
        }

        MouseArea {
          id: incMouse
          anchors.fill: parent
          hoverEnabled: true
          enabled: stepper.canInc
          cursorShape: stepper.canInc ? Qt.PointingHandCursor : Qt.ArrowCursor
          onClicked: stepper.step(1)
        }
      }
    }
  }
}
