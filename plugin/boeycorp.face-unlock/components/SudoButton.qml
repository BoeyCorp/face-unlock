import QtQuick
import qs.Commons

// A button of the sudo banner, with its key in a small box. `filled` draws
// the button that Enter presses.
Rectangle {
  id: btn
  property string label: ""
  property string keyHint: ""
  property string glyph: ""
  property color tone: t.accent
  property bool filled: false
  signal clicked()

  FuTheme { id: t }

  height: 38
  radius: 3
  opacity: enabled ? 1 : 0.35
  color: filled ? tone : (mouse.containsMouse && enabled ? t.alpha(tone, 0.12) : "transparent")
  border.width: 2
  border.color: enabled ? tone : t.outline
  Behavior on color { ColorAnimation { duration: Style.duration(120) } }

  Row {
    anchors.centerIn: parent
    spacing: 8
    PlainText {
      visible: btn.glyph !== ""
      text: btn.glyph
      color: btn.filled ? t.bg : btn.tone
      font.pixelSize: 13
      anchors.verticalCenter: parent.verticalCenter
    }
    PlainText {
      text: btn.label
      color: btn.filled ? t.bg : (btn.enabled ? btn.tone : t.dim)
      bold: btn.filled
      font.pixelSize: 13
      anchors.verticalCenter: parent.verticalCenter
    }
    Rectangle {
      visible: btn.keyHint !== ""
      width: hint.implicitWidth + 8; height: hint.implicitHeight + 2
      color: "transparent"
      radius: 2
      border.width: 1
      border.color: btn.filled ? t.alpha(t.bg, 0.6) : t.alpha(btn.tone, 0.6)
      anchors.verticalCenter: parent.verticalCenter
      PlainText {
        id: hint
        anchors.centerIn: parent
        text: btn.keyHint
        color: btn.filled ? t.bg : btn.tone
        font.pixelSize: 9
      }
    }
  }

  MouseArea {
    id: mouse
    anchors.fill: parent
    hoverEnabled: true
    enabled: btn.enabled
    cursorShape: btn.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
    onClicked: btn.clicked()
  }
}
