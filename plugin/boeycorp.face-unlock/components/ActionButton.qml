import QtQuick
import QtQuick.Controls
import qs.Commons
import qs.Ui

// Omarchy button feel at Agent Hub size (10 px) with a tinted icon.
// `sudo` adds a tag: the action opens a terminal for the password.
// `red` or `iconColor` tints the icon.
BorderSurface {
  id: btn
  property string iconText: ""
  property string label: ""
  property bool sudo: false
  property bool red: false
  property bool active: false
  property string tooltipText: ""
  property color iconColor: red ? t.urgent : t.accent
  signal clicked()

  readonly property string displayText: label + (sudo ? " · sudo" : "")

  FuTheme { id: t }
  opacity: enabled ? 1 : 0.45
  radius: 3
  padding: 0
  implicitWidth: row.implicitWidth + 16
  implicitHeight: Math.max(24, row.implicitHeight + 8)

  color: !enabled ? "transparent"
    : mouse.pressed ? Style.pressedFillFor(t.fg, iconColor)
    : mouse.containsMouse ? Style.hoverFillFor(t.fg, iconColor)
    : active ? t.alpha(iconColor, 0.14)
    : "transparent"
  borderSpec: active ? Border.flat(t.alpha(iconColor, 0.35), 1)
    : (mouse.containsMouse && enabled ? Border.flat(t.outline, 1) : Border.none())

  Behavior on color { ColorAnimation { duration: Style.duration(120) } }

  scale: mouse.pressed && enabled ? 0.97 : 1
  Behavior on scale {
    NumberAnimation {
      duration: Style.duration(160)
      easing.type: Easing.Bezier
      easing.bezierCurve: Style.easeOut
    }
  }

  Row {
    id: row
    anchors.centerIn: parent
    spacing: 6
    PlainText {
      visible: btn.iconText !== ""
      text: btn.iconText
      color: btn.iconColor
      font.pixelSize: t.sizeRow + 1
      anchors.verticalCenter: parent.verticalCenter
    }
    PlainText {
      visible: btn.displayText !== ""
      text: btn.displayText
      color: t.fg
      bold: btn.active
      font.pixelSize: t.sizeRow
      anchors.verticalCenter: parent.verticalCenter
    }
  }

  MouseArea {
    id: mouse
    anchors.fill: parent
    scale: 1 / btn.scale
    hoverEnabled: true
    enabled: btn.enabled
    cursorShape: btn.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
    onClicked: btn.clicked()
  }

  PanelToolTip {
    visible: btn.tooltipText !== "" && mouse.containsMouse
    delay: 220
    width: 280
    // Qt centers a ToolTip with implicitWidth, the width of the text on one
    // line. A long text then moves the tooltip far from the item: use the
    // real size.
    x: (parent.width - width) / 2
    y: -height - 4
    // Draw inside the panel window. Qt 6.12 can show a ToolTip as its own
    // window, and the compositor then places it far from the item.
    popupType: Popup.Item
    fontSize: t.sizeNote + 1
    text: btn.tooltipText
  }
}
