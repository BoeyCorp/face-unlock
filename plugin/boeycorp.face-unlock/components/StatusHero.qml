import QtQuick
import QtQuick.Layouts

// Item 3: status hero with a 64 px state-colored ring and halo.
RowLayout {
  id: hero
  property color tone: t.green
  property string icon: "\u{F0C7B}"
  property string title: ""
  property string subtitle: ""

  FuTheme { id: t }
  Layout.fillWidth: true
  spacing: 14

  Item {
    Layout.preferredWidth: 76
    Layout.preferredHeight: 76
    Layout.alignment: Qt.AlignVCenter

    // Outer soft halo ring.
    Rectangle {
      anchors.fill: parent
      radius: width / 2
      color: "transparent"
      border.width: 1
      border.color: t.alpha(hero.tone, 0.35)
    }

    // Main 64 px status ring.
    Rectangle {
      anchors.centerIn: parent
      width: 64
      height: 64
      radius: 32
      color: t.alpha(hero.tone, 0.12)
      border.width: 3
      border.color: hero.tone

      PlainText {
        anchors.centerIn: parent
        text: hero.icon
        color: hero.tone
        font.pixelSize: 30
      }
    }
  }

  ColumnLayout {
    Layout.fillWidth: true
    Layout.alignment: Qt.AlignVCenter
    spacing: 2

    PlainText {
      Layout.fillWidth: true
      text: hero.title
      color: hero.tone
      bold: true
      font.pixelSize: 15
      elide: Text.ElideRight
    }

    PlainText {
      Layout.fillWidth: true
      text: hero.subtitle
      color: t.dim
      font.pixelSize: t.sizeNote
      wrapMode: Text.WordWrap
    }
  }
}
