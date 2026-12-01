import QtQuick
import QtQuick.Layouts
import qs.Commons
import qs.Commons as Commons

// Item 2: lockout meter. Shows segmented failed scans (green -> yellow -> red)
// normally, and switches to a countdown progress bar during a lockout.
ColumnLayout {
  id: meter
  property int failures: 0
  property int limit: 5
  property int lockoutLeft: 0
  property int lockoutTotal: 300
  property string clockText: ""
  property string lengthLabel: ""

  readonly property bool lockedOut: lockoutLeft > 0
  readonly property int safeLimit: Math.max(1, Math.min(20, limit))
  readonly property int clampedFailures: Math.max(0, Math.min(safeLimit, failures))
  readonly property real countdownRatio: lockoutTotal > 0 ? Math.max(0, Math.min(1, lockoutLeft / lockoutTotal)) : 0

  FuTheme { id: t }
  Commons.Translations { id: strings; directory: Qt.resolvedUrl("../i18n") }
  Layout.fillWidth: true
  spacing: 6

  function segColor(index) {
    if (safeLimit === 1) return t.urgent
    if (index >= safeLimit - 1) return t.urgent
    if ((index + 1) / safeLimit <= 0.45) return t.green
    return t.warning
  }

  readonly property color failureTone: clampedFailures > 0 ? segColor(clampedFailures - 1) : t.green

  // Header label and value.
  RowLayout {
    Layout.fillWidth: true
    spacing: 6
    PlainText {
      Layout.fillWidth: true
      text: meter.lockedOut ? strings.t("lockout.faceOff") : strings.t("lockout.failedScans")
    }
    PlainText {
      text: meter.lockedOut
        ? strings.t("lockout.left").arg(meter.clockText)
        : (meter.failures + " / " + meter.safeLimit)
      bold: true
      color: meter.lockedOut ? t.warning : meter.failureTone
    }
  }

  // Normal mode: segmented bar.
  RowLayout {
    visible: !meter.lockedOut
    Layout.fillWidth: true
    spacing: 3
    Repeater {
      model: meter.safeLimit
      delegate: Rectangle {
        required property int index
        Layout.fillWidth: true
        Layout.preferredHeight: 6
        radius: 2
        color: index < meter.clampedFailures ? meter.segColor(index) : t.trackSoft
        Behavior on color { ColorAnimation { duration: Style.duration(120) } }
      }
    }
  }

  // Lockout mode: countdown bar.
  Rectangle {
    visible: meter.lockedOut
    Layout.fillWidth: true
    Layout.preferredHeight: 6
    radius: 3
    color: t.trackSoft
    clip: true

    Rectangle {
      anchors.left: parent.left
      anchors.top: parent.top
      anchors.bottom: parent.bottom
      width: Math.round(parent.width * meter.countdownRatio)
      radius: 3
      color: t.warning
      Behavior on width { NumberAnimation { duration: Style.duration(180); easing.type: Easing.OutCubic } }
    }
  }

  // Footer hints.
  RowLayout {
    Layout.fillWidth: true
    spacing: 6
    PlainText {
      Layout.fillWidth: true
      text: meter.lockedOut
        ? strings.t("lockout.duration").arg(meter.lengthLabel)
        : strings.t("lockout.limitAt").arg(meter.safeLimit)
      color: t.dim
      font.pixelSize: t.sizeLabel
      elide: Text.ElideRight
    }
    PlainText {
      text: meter.lockedOut ? strings.t("lockout.passwordWorks") : strings.t("lockout.resetsOnMatch")
      color: t.dim
      font.pixelSize: t.sizeLabel
    }
  }
}
