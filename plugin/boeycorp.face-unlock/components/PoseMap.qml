import QtQuick
import QtQuick.Layouts
import qs.Commons as Commons

// Item 5: 3x3 cross pose map paired with the enrolled face profile list.
RowLayout {
  id: map
  property var profiles: []
  signal removeRequested(int profileId)

  FuTheme { id: t }
  Layout.fillWidth: true
  spacing: 12

  function hasPose(pose) {
    var list = profiles || []
    var pat = pose === "centre" ? /(^|[-_ ])(centre|center)($|[-_ ])/i
      : new RegExp("(^|[-_ ])" + pose + "($|[-_ ])", "i")
    for (var i = 0; i < list.length; i++) {
      if (pat.test(String(list[i].label || ""))) return true
    }
    return false
  }

  function formatShortDate(raw) {
    var s = String(raw || "")
    var m = s.match(/^(\d{4})-(\d{2})-(\d{2})/)
    if (!m) return s.substring(0, 10)
    var d = new Date(Number(m[1]), Number(m[2]) - 1, Number(m[3]))
    if (isNaN(d.getTime())) return s.substring(0, 10)
    return Qt.locale(Commons.I18n.formatLocale).toString(d, "dd MMM")
  }

  readonly property var cells: [
    { pose: "", glyph: "" },
    { pose: "up", glyph: "\u{F005D}" },
    { pose: "", glyph: "" },
    { pose: "left", glyph: "\u{F004D}" },
    { pose: "centre", glyph: "\u{F0C7B}" },
    { pose: "right", glyph: "\u{F0054}" },
    { pose: "", glyph: "" },
    { pose: "down", glyph: "\u{F0045}" },
    { pose: "", glyph: "" }
  ]

  // 3x3 directional cross.
  Grid {
    columns: 3
    spacing: 4
    Layout.alignment: Qt.AlignVCenter
    Repeater {
      model: map.cells
      delegate: Rectangle {
        required property var modelData
        readonly property bool active: modelData.pose !== "" && map.hasPose(modelData.pose)
        width: 30
        height: 30
        radius: 4
        color: modelData.pose === "" ? "transparent" : (active ? t.alpha(t.accent, 0.22) : t.trackSoft)
        border.width: active ? 1 : 0
        border.color: active ? t.alpha(t.accent, 0.55) : "transparent"

        PlainText {
          visible: modelData.pose !== ""
          anchors.centerIn: parent
          text: modelData.glyph
          font.pixelSize: t.sizeIcon
          color: parent.active ? t.accent : t.dim
        }
      }
    }
  }

  // Enrolled profile list beside the cross.
  ColumnLayout {
    Layout.fillWidth: true
    Layout.alignment: Qt.AlignVCenter
    spacing: 3
    Repeater {
      model: map.profiles || []
      delegate: RowLayout {
        required property var modelData
        Layout.fillWidth: true
        spacing: 6

        PlainText { text: "●"; color: t.accent; font.pixelSize: t.sizeNote }
        PlainText {
          text: String(modelData.label || "")
          font.pixelSize: t.sizeNote
          elide: Text.ElideRight
          Layout.fillWidth: true
        }
        PlainText {
          text: "#" + modelData.id + " · " + map.formatShortDate(modelData.date)
          color: t.dim
          font.pixelSize: t.sizeNote
        }
        PlainText {
          text: "\u{F0156}"
          color: t.urgent
          font.pixelSize: t.sizeNote
          MouseArea {
            anchors.fill: parent
            anchors.margins: -4
            cursorShape: Qt.PointingHandCursor
            onClicked: map.removeRequested(Number(modelData.id))
          }
        }
      }
    }
  }
}
