import QtQuick

// A flat button with an icon glyph. `red` marks a destructive or emergency
// action. `sudo` adds a tag: the action opens a terminal for the password.
Rectangle {
  id: btn
  property string text: ""
  property string icon: ""
  property bool red: false
  property bool sudo: false
  property bool small: false
  signal clicked()

  FuTheme { id: t }
  implicitWidth: row.implicitWidth + (small ? 18 : 22)
  implicitHeight: small ? 24 : 30
  radius: t.smallRadius
  color: mouse.containsMouse ? t.controlHot : t.control
  opacity: enabled ? 1 : 0.45

  Row {
    id: row
    anchors.centerIn: parent
    spacing: 7
    PlainText {
      visible: btn.icon.length > 0
      text: btn.icon
      color: btn.red ? t.urgent : t.accent
      font.pixelSize: t.caption + 1
      anchors.verticalCenter: parent.verticalCenter
    }
    PlainText { text: btn.text; font.pixelSize: t.caption + 1; anchors.verticalCenter: parent.verticalCenter }
    Tag { text: "sudo"; visible: btn.sudo; anchors.verticalCenter: parent.verticalCenter }
  }

  MouseArea {
    id: mouse
    anchors.fill: parent
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    enabled: btn.enabled
    onClicked: btn.clicked()
  }
}
