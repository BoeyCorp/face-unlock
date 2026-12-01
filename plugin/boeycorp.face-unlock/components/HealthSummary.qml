import QtQuick
import QtQuick.Layouts
import qs.Commons
import qs.Commons as Commons

// Item 4: self-test summary bar, per-check color chips, and warning/fail fix lines.
ColumnLayout {
  id: health
  property var checks: []

  readonly property int total: checks ? checks.length : 0
  readonly property int passCount: {
    var n = 0
    for (var i = 0; i < total; i++) if (checks[i].result === "PASS") n++
    return n
  }
  readonly property int warnCount: {
    var n = 0
    for (var i = 0; i < total; i++) if (checks[i].result === "WARN") n++
    return n
  }
  readonly property int failCount: {
    var n = 0
    for (var i = 0; i < total; i++) if (checks[i].result !== "PASS" && checks[i].result !== "WARN") n++
    return n
  }
  readonly property var issues: {
    var out = []
    for (var i = 0; i < total; i++) {
      if (checks[i].result !== "PASS") out.push(checks[i])
    }
    return out
  }
  readonly property color summaryTone: failCount > 0 ? t.urgent : (warnCount > 0 ? t.warning : t.green)

  function toneFor(result) {
    if (result === "PASS") return t.green
    if (result === "WARN") return t.warning
    return t.urgent
  }

  function iconFor(result) {
    if (result === "PASS") return "\u{F012C}"
    if (result === "WARN") return "\u{F0026}"
    return "\u{F0156}"
  }

  FuTheme { id: t }
  Commons.Translations { id: strings; directory: Qt.resolvedUrl("../i18n") }
  Layout.fillWidth: true
  spacing: 6

  // Summary header.
  RowLayout {
    Layout.fillWidth: true
    spacing: 6
    PlainText { Layout.fillWidth: true; text: strings.t("health.selftest") }
    PlainText {
      text: strings.t("health.okCount").arg(health.passCount).arg(health.total)
      bold: true
      color: health.summaryTone
    }
  }

  // Stacked pass / warn / fail bar.
  Rectangle {
    Layout.fillWidth: true
    Layout.preferredHeight: 6
    radius: 3
    color: t.trackSoft
    clip: true

    Row {
      anchors.fill: parent
      Rectangle {
        visible: health.passCount > 0 && health.total > 0
        width: health.total > 0 ? Math.round(parent.width * health.passCount / health.total) : 0
        height: parent.height
        color: t.green
      }
      Rectangle {
        visible: health.warnCount > 0 && health.total > 0
        width: health.total > 0 ? Math.round(parent.width * health.warnCount / health.total) : 0
        height: parent.height
        color: t.warning
      }
      Rectangle {
        visible: health.failCount > 0 && health.total > 0
        width: health.total > 0 ? Math.max(0, parent.width - Math.round(parent.width * (health.passCount + health.warnCount) / health.total)) : 0
        height: parent.height
        color: t.urgent
      }
    }
  }

  // Color-coded chip per check.
  Flow {
    Layout.fillWidth: true
    spacing: 4
    Repeater {
      model: health.checks || []
      delegate: Rectangle {
        required property var modelData
        readonly property color chipTone: health.toneFor(modelData.result)
        radius: 3
        color: t.alpha(chipTone, 0.12)
        border.width: 1
        border.color: t.alpha(chipTone, 0.35)
        implicitHeight: 18
        implicitWidth: chipRow.implicitWidth + 12

        Row {
          id: chipRow
          anchors.centerIn: parent
          spacing: 4
          PlainText {
            text: health.iconFor(modelData.result)
            color: chipTone
            font.pixelSize: t.sizeLabel
            bold: true
          }
          PlainText {
            text: String(modelData.check || "")
            color: chipTone
            font.pixelSize: t.sizeLabel
            bold: true
          }
        }
      }
    }
  }

  // Fix/detail lines for warnings and failures.
  Repeater {
    model: health.issues
    delegate: RowLayout {
      required property var modelData
      readonly property color issueTone: health.toneFor(modelData.result)
      Layout.fillWidth: true
      spacing: 5
      PlainText {
        text: health.iconFor(modelData.result)
        color: parent.issueTone
        font.pixelSize: t.sizeNote
        Layout.alignment: Qt.AlignTop
      }
      PlainText {
        Layout.fillWidth: true
        text: String(modelData.check || "") + ": " + String(modelData.detail || "")
        color: parent.issueTone
        font.pixelSize: t.sizeNote
        wrapMode: Text.WordWrap
      }
    }
  }
}
