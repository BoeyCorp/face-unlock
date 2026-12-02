import QtQuick
import QtQuick.Layouts
import qs.Commons
import qs.Ui

// Omarchy-style selectable device/choice rows using BorderSurface and Style
// tokens (matches built-in Audio/Network/Bluetooth device pickers).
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

  readonly property real corner: Style.cornerRadius > 0 ? Math.min(Style.cornerRadius, 6) : 0

  Repeater {
    model: rows.choices
    delegate: BorderSurface {
      id: item
      required property var modelData
      readonly property bool selected: rows.current === modelData.id
      readonly property bool hot: mouse.containsMouse && rows.enabled

      Layout.fillWidth: true
      implicitHeight: 28 + borderTop + borderBottom
      radius: rows.corner

      color: !rows.enabled ? (selected ? Style.selectedFillFor(t.fg, rows.accent) : Style.normalFillFor(t.fg, rows.accent))
        : mouse.pressed ? Style.pressedFillFor(t.fg, rows.accent)
        : hot ? Style.hoverFillFor(t.fg, rows.accent)
        : selected ? Style.selectedFillFor(t.fg, rows.accent)
        : Style.normalFillFor(t.fg, rows.accent)

      borderSpec: hot
        ? Border.controlSpec("hover-cursor", t.fg, rows.accent)
        : (selected
          ? Border.controlSpec("selected", t.fg, rows.accent)
          : Border.controlSpec("normal", t.fg, rows.accent))

      Behavior on color { ColorAnimation { duration: Style.duration(100) } }

      scale: mouse.pressed && rows.enabled ? 0.99 : 1
      Behavior on scale {
        NumberAnimation {
          duration: Style.duration(140)
          easing.type: Easing.Bezier
          easing.bezierCurve: Style.easeOut
        }
      }

      RowLayout {
        anchors.fill: parent
        anchors.leftMargin: item.borderLeft + 10
        anchors.rightMargin: item.borderRight + 10
        spacing: 8

        PlainText {
          text: item.selected ? "\u{F012C}" : "\u{F0100}"
          color: item.selected ? Style.selectedStateColor(t.fg, rows.accent) : t.dim
          font.pixelSize: t.sizeRow + 1
          bold: item.selected
        }

        PlainText {
          Layout.fillWidth: true
          text: String(item.modelData.label || "")
          color: item.selected ? t.fg : t.dim
          bold: item.selected
          elide: Text.ElideRight
        }
      }

      MouseArea {
        id: mouse
        anchors.fill: parent
        scale: 1 / item.scale
        hoverEnabled: true
        enabled: rows.enabled
        cursorShape: rows.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: if (!item.selected) rows.picked(item.modelData.id)
      }
    }
  }
}
