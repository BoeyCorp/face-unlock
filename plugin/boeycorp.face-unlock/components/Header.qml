import QtQuick
import QtQuick.Layouts
import qs.Commons
import qs.Ui

// Agent Hub header card: padding 8, title 13 bold, subtitle 9, 22x22 icon buttons.
BorderSurface {
  id: hdr
  property string title: ""
  property string subtitle: ""
  property color subtitleColor: t.dim
  property bool busy: false
  default property alias buttons: buttonRow.data

  FuTheme { id: t }
  Layout.fillWidth: true
  color: t.card
  borderSpec: Border.flat(t.cardBorder, 1)
  padding: 8
  radius: Style.cornerRadius
  implicitHeight: row.implicitHeight + contentTopInset + contentBottomInset

  RowLayout {
    id: row
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.top: parent.top
    anchors.topMargin: hdr.contentTopInset
    anchors.rightMargin: hdr.contentRightInset
    anchors.leftMargin: hdr.contentLeftInset
    spacing: 6

    ColumnLayout {
      Layout.fillWidth: true
      spacing: 1
      PlainText { text: hdr.title; bold: true; font.pixelSize: t.sizeTitle }
      PlainText {
        Layout.fillWidth: true
        text: hdr.subtitle
        color: hdr.subtitleColor
        font.pixelSize: t.sizeNote
        elide: Text.ElideRight
      }
    }

    RowLayout {
      id: buttonRow
      spacing: 4
    }
  }
}
