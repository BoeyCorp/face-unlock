import QtQuick
import QtQuick.Layouts
import qs.Commons
import qs.Ui

// Agent Hub SectionCard: padding 10, title 11 bold, subtitle 9 dim, body spacing 6.
// Supports an area-colored icon + title (Item 1) and multiple tinted header badges (Item 8).
BorderSurface {
  id: section
  property string icon: ""
  property string title: ""
  property color titleColor: danger ? t.urgent : t.fg
  property string subtitle: ""
  property string badgeText: ""        // legacy single badge fallback
  property var badges: []              // [{ text, tone }]
  property bool danger: false
  default property alias content: body.data

  readonly property var resolvedBadges: {
    if (badges && badges.length > 0) return badges
    if (badgeText !== "") return [{ text: badgeText, tone: badgeText === "sudo" ? t.warning : t.dim }]
    return []
  }

  FuTheme { id: t }
  Layout.fillWidth: true
  Layout.minimumWidth: 0
  color: t.card
  borderSpec: Border.flat(danger ? t.alpha(t.urgent, 0.45) : t.cardBorder, 1)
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
      visible: section.title !== "" || section.resolvedBadges.length > 0
      Layout.fillWidth: true
      Layout.minimumHeight: 18
      spacing: 6

      PlainText {
        visible: section.icon !== ""
        Layout.preferredWidth: 14
        horizontalAlignment: Text.AlignHCenter
        text: section.icon
        color: section.titleColor
        font.pixelSize: 12
      }
      PlainText {
        Layout.fillWidth: true
        text: section.title
        color: section.titleColor
        bold: true
        font.pixelSize: t.sizeSection
        elide: Text.ElideRight
      }
      Repeater {
        model: section.resolvedBadges
        delegate: Badge {
          required property var modelData
          text: String(modelData.text || "")
          tone: modelData.tone !== undefined ? modelData.tone : t.dim
          Layout.alignment: Qt.AlignVCenter | Qt.AlignRight
        }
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
