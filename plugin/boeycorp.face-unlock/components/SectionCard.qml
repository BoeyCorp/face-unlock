import QtQuick
import QtQuick.Layouts
import qs.Commons
import qs.Ui

// Agent Hub SectionCard: padding 10, title 11 bold, subtitle 9 dim, body spacing 6.
BorderSurface {
  id: section
  property string title: ""
  property string subtitle: ""
  property string badgeText: ""        // "sudo" or "off by default"
  property bool danger: false
  default property alias content: body.data

  FuTheme { id: t }
  Layout.fillWidth: true
  Layout.minimumWidth: 0
  color: t.card
  borderSpec: Border.flat(danger ? t.alpha(t.urgent, 0.5) : t.cardBorder, 1)
  padding: 10
  radius: Style.cornerRadius
  implicitHeight: body.implicitHeight + contentTopInset + contentBottomInset
  clip: true

  ColumnLayout {
    id: body
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.top: parent.top
    anchors.topMargin: section.contentTopInset
    anchors.rightMargin: section.contentRightInset
    anchors.leftMargin: section.contentLeftInset
    spacing: 6

    RowLayout {
      visible: section.title !== "" || section.badgeText !== ""
      Layout.fillWidth: true
      Layout.minimumHeight: 18
      spacing: 6

      PlainText {
        Layout.fillWidth: true
        text: section.title
        bold: true
        font.pixelSize: t.sizeSection
        elide: Text.ElideRight
      }
      Badge {
        visible: section.badgeText !== ""
        text: section.badgeText
        tone: section.badgeText === "sudo" ? t.warning : t.dim
        Layout.alignment: Qt.AlignVCenter | Qt.AlignRight
      }
    }

    PlainText {
      visible: section.subtitle !== ""
      Layout.fillWidth: true
      text: section.subtitle
      color: t.dim
      font.pixelSize: t.sizeNote
      wrapMode: Text.WordWrap
    }
  }
}
