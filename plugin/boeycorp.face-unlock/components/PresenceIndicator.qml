import QtQuick
import QtQuick.Layouts
import qs.Commons
import qs.Commons as Commons

// Item 7: presence light (green glow when face seen, grey when away/off)
// and countdown bar to auto-lock.
ColumnLayout {
  id: presence
  property bool active: false          // attention mode enabled & running
  property bool attentionOn: false     // attention mode toggled on in config
  property var present: null           // true | false | null
  property string attentionState: ""   // watching | paused | locked | battery | unknown
  property int lastSeen: 0             // wall-clock seconds from attention.json
  property int awaySeconds: 60         // configured auto-lock threshold
  property double nowSec: Date.now() / 1000

  readonly property bool faceSeen: active && present === true
  readonly property bool away: active && present === false
  readonly property int elapsed: lastSeen > 0 ? Math.max(0, Math.round(nowSec - lastSeen)) : 0
  readonly property int leftSeconds: away ? Math.max(0, awaySeconds - elapsed) : awaySeconds
  readonly property real barRatio: awaySeconds > 0 ? Math.max(0, Math.min(1, leftSeconds / awaySeconds)) : 0
  readonly property color barColor: away ? t.warning : (faceSeen ? t.cyan : t.dim)

  FuTheme { id: t }
  Commons.Translations { id: strings; directory: Qt.resolvedUrl("../i18n") }
  Layout.fillWidth: true
  spacing: 6

  function formatDuration(s) {
    return s >= 60 && s % 60 === 0 ? strings.t("unit.min").arg(s / 60) : strings.t("unit.s").arg(s)
  }

  // Presence indicator row.
  RowLayout {
    Layout.fillWidth: true
    spacing: 10

    Item {
      Layout.preferredWidth: 24
      Layout.preferredHeight: 24
      Layout.alignment: Qt.AlignVCenter

      // Outer glow when a face is seen.
      Rectangle {
        visible: presence.faceSeen
        anchors.centerIn: parent
        width: 24
        height: 24
        radius: 12
        color: t.alpha(t.green, 0.16)
      }
      Rectangle {
        visible: presence.faceSeen
        anchors.centerIn: parent
        width: 20
        height: 20
        radius: 10
        color: t.alpha(t.green, 0.24)
      }

      // Main 14 px indicator dot.
      Rectangle {
        anchors.centerIn: parent
        width: 14
        height: 14
        radius: 7
        color: presence.faceSeen ? t.green : t.dim
        Behavior on color { ColorAnimation { duration: Style.duration(180) } }
      }
    }

    PlainText {
      Layout.fillWidth: true
      bold: true
      text: !presence.attentionOn ? strings.t("off")
        : (!presence.active ? strings.t("attention.stopped")
        : (presence.faceSeen ? strings.t("presence.faceSeen")
        : (presence.away ? strings.t("presence.noFace") : strings.t("presence.paused"))))
      color: presence.faceSeen ? t.green
        : (presence.away ? t.warning
        : (presence.attentionOn && !presence.active ? t.warning : t.dim))
      elide: Text.ElideRight
    }

    PlainText {
      visible: presence.faceSeen || presence.away || (presence.active && presence.present === null)
      text: presence.faceSeen
        ? (presence.lastSeen > 0 ? strings.t("presence.ago").arg(presence.formatDuration(presence.elapsed)) : strings.t("presence.now"))
        : (presence.away
          ? strings.t("presence.for").arg(presence.formatDuration(presence.elapsed))
          : (presence.attentionState === "battery" ? strings.t("presence.battery") : strings.t("presence.cameraBusy")))
      color: t.dim
      font.pixelSize: t.sizeNote
    }
  }

  // Countdown bar (shown when attention mode is actively watching).
  ColumnLayout {
    visible: presence.faceSeen || presence.away
    Layout.fillWidth: true
    spacing: 4

    RowLayout {
      Layout.fillWidth: true
      spacing: 6
      PlainText { Layout.fillWidth: true; text: strings.t("presence.autoLock") }
      PlainText {
        text: presence.away
          ? strings.t("lockout.left").arg(presence.formatDuration(presence.leftSeconds))
          : presence.formatDuration(presence.awaySeconds)
        bold: true
        color: presence.barColor
      }
    }

    Rectangle {
      Layout.fillWidth: true
      Layout.preferredHeight: 6
      radius: 3
      color: t.trackSoft
      clip: true

      Rectangle {
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        width: Math.round(parent.width * presence.barRatio)
        radius: 3
        color: presence.barColor
        Behavior on width { NumberAnimation { duration: Style.duration(180); easing.type: Easing.OutCubic } }
        Behavior on color { ColorAnimation { duration: Style.duration(150) } }
      }
    }

    RowLayout {
      Layout.fillWidth: true
      spacing: 6
      PlainText {
        Layout.fillWidth: true
        text: strings.t("presence.countsDown")
        color: t.dim
        font.pixelSize: t.sizeLabel
        elide: Text.ElideRight
      }
      PlainText {
        text: strings.t("presence.resetsOnFace")
        color: t.dim
        font.pixelSize: t.sizeLabel
      }
    }
  }
}
