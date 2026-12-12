import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.Commons
import qs.Commons as Commons
import qs.Ui

// Self-test summary bar, interactive per-check color chips with hover details
// (description, meaning of any warning/failure, and fix), plus issue summary lines.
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

  function checkSlug(name) {
    switch (String(name || "")) {
    case "howdy": return "howdy"
    case "models dir": return "modelsDir"
    case "model hashes": return "modelHashes"
    case "enrolled": return "enrolled"
    case "IR camera": return "irCamera"
    case "RGB camera": return "rgbCamera"
    case "IR priority": return "irPriority"
    case "RGB priority": return "rgbPriority"
    case "camera rule": return "cameraRule"
    case "Howdy camera": return "howdyCamera"
    case "enrollment": return "cameraEnrollment"
    case "IR emitter": return "irEmitter"
    case "PAM include": return "pamInclude"
    case "PAM gate": return "pamGate"
    case "password stack": return "passwordStack"
    case "sudo": return "sudo"
    case "lock screen": return "lockScreen"
    case "update hook": return "updateHook"
    case "old shim": return "oldShim"
    case "old wrapper": return "oldWrapper"
    case "old delay script": return "oldDelay"
    case "config": return "config"
    case "lockout": return "lockout"
    case "attention": return "attention"
    case "snapshot dir": return "snapshotDir"
    default: return ""
    }
  }

  function checkDescription(name) {
    var slug = checkSlug(name)
    return slug ? strings.t("health.desc." + slug) : ""
  }

  // Returns { meaning, fix } tailored to the specific check and live detail text.
  function issueGuidance(name, result, detail) {
    var d = String(detail || "")
    switch (String(name || "")) {
    case "howdy":
      return { meaning: strings.t("health.mean.howdy"), fix: strings.t("health.fix.howdy") }
    case "models dir":
      return { meaning: strings.t("health.mean.modelsDir"), fix: strings.t("health.fix.modelsDir") }
    case "model hashes":
      if (d.indexOf("not pinned") >= 0)
        return { meaning: strings.t("health.mean.modelHashesUnpinned"), fix: strings.t("health.fix.modelHashesUnpinned") }
      if (d.indexOf("needs sudo") >= 0)
        return { meaning: strings.t("health.mean.modelHashesSudo"), fix: strings.t("health.fix.modelHashesSudo") }
      return { meaning: strings.t("health.mean.modelHashesMismatch"), fix: strings.t("health.fix.modelHashesMismatch") }
    case "enrolled":
      return { meaning: strings.t("health.mean.enrolled"), fix: strings.t("health.fix.enrolled") }
    case "IR camera":
      if (result === "WARN")
        return { meaning: strings.t("health.mean.irCameraFormat"), fix: strings.t("health.fix.irCamera") }
      return { meaning: strings.t("health.mean.irCameraMissing"), fix: strings.t("health.fix.irCamera") }
    case "RGB camera":
      return { meaning: strings.t("health.mean.rgbCamera"), fix: strings.t("health.fix.rgbCamera") }
    case "IR priority":
    case "RGB priority":
      return { meaning: strings.t("health.mean.priorityMissing"), fix: strings.t("health.fix.priorityMissing") }
    case "camera rule":
      return { meaning: strings.t("health.mean.cameraRule"), fix: strings.t("health.fix.cameraRule") }
    case "Howdy camera":
      return { meaning: strings.t("health.mean.howdyCamera"), fix: strings.t("health.fix.cameraRule") }
    case "enrollment":
      return { meaning: strings.t("health.mean.cameraEnrollment"), fix: strings.t("health.fix.cameraEnrollment").arg(d.replace(/^no models from (\S+): .*$/, "$1")) }
    case "IR emitter":
      if (d.indexOf("setup-howdy") >= 0)
        return { meaning: strings.t("health.mean.irEmitterPam"), fix: strings.t("health.fix.irEmitterPam") }
      if (d.indexOf("not migrated") >= 0)
        return { meaning: strings.t("health.mean.irEmitterMigrate"), fix: strings.t("health.fix.irEmitterMigrate") }
      if (d.indexOf("failed") >= 0)
        return { meaning: strings.t("health.mean.irEmitterFailed"), fix: strings.t("health.fix.irEmitterFailed") }
      if (d.indexOf("disabled") >= 0)
        return { meaning: strings.t("health.mean.irEmitterDisabled"), fix: strings.t("health.fix.irEmitterDisabled") }
      return { meaning: strings.t("health.mean.irEmitterOff"), fix: strings.t("health.fix.irEmitterOff") }
    case "PAM include":
      if (d.indexOf("placeholder") >= 0)
        return { meaning: strings.t("health.mean.pamPlaceholder"), fix: strings.t("health.fix.pamPlaceholder") }
      return { meaning: strings.t("health.mean.pamInclude"), fix: strings.t("health.fix.pamInclude") }
    case "PAM gate":
      return { meaning: strings.t("health.mean.pamGate"), fix: strings.t("health.fix.pamGate") }
    case "password stack":
      return { meaning: strings.t("health.mean.passwordStack"), fix: strings.t("health.fix.passwordStack") }
    case "sudo":
      if (d.indexOf("lines were added") >= 0)
        return { meaning: strings.t("health.mean.sudoChanged"), fix: strings.t("health.fix.sudoChanged") }
      if (d.indexOf("old sudo") >= 0)
        return { meaning: strings.t("health.mean.sudoOld"), fix: strings.t("health.fix.sudoOld") }
      return { meaning: strings.t("health.mean.sudoOn"), fix: strings.t("health.fix.sudoOn") }
    case "lock screen":
      if (d.indexOf("upstream changed") >= 0)
        return { meaning: strings.t("health.mean.lockScreenOutdated"), fix: strings.t("health.fix.lockScreen") }
      return { meaning: strings.t("health.mean.lockScreenStock"), fix: strings.t("health.fix.lockScreen") }
    case "update hook":
      return { meaning: strings.t("health.mean.updateHook"), fix: strings.t("health.fix.updateHook") }
    case "old shim":
    case "old wrapper":
    case "old delay script":
      return { meaning: strings.t("health.mean.legacy"), fix: strings.t("health.fix.legacy").arg(d) }
    case "config":
      if (d.indexOf("ignored line") >= 0)
        return { meaning: strings.t("health.mean.configIgnored"), fix: strings.t("health.fix.configIgnored") }
      return { meaning: strings.t("health.mean.configMissing"), fix: strings.t("health.fix.configMissing") }
    case "lockout":
      return { meaning: strings.t("health.mean.lockout"), fix: strings.t("health.fix.lockout") }
    case "attention":
      return { meaning: strings.t("health.mean.attention"), fix: strings.t("health.fix.attention") }
    case "snapshot dir":
      return { meaning: strings.t("health.mean.snapshotDir"), fix: strings.t("health.fix.snapshotDir") }
    default:
      return { meaning: d, fix: "" }
    }
  }

  function tooltipFor(item) {
    if (!item) return ""
    var name = String(item.check || "")
    var result = String(item.result || "")
    var detail = String(item.detail || "")
    var lines = []

    var header = iconFor(result) + " " + name + " · " + result
    lines.push(header)

    var desc = checkDescription(name)
    if (desc) lines.push(desc)

    if (result === "PASS") {
      if (detail) lines.push(strings.t("health.tip.status").arg(detail))
    } else {
      var g = issueGuidance(name, result, detail)
      if (detail) lines.push(strings.t("health.tip.current").arg(detail))
      if (g.meaning) lines.push(strings.t("health.tip.meaning").arg(g.meaning))
      if (g.fix) lines.push(strings.t("health.tip.fix").arg(g.fix))
    }
    return lines.join("\n\n")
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

  // Color-coded chip per check with rich hover tooltip.
  Flow {
    id: chipFlow
    Layout.fillWidth: true
    spacing: 4
    Repeater {
      model: health.checks || []
      delegate: Rectangle {
        id: chip
        required property var modelData
        readonly property color chipTone: health.toneFor(modelData.result)
        readonly property bool hovered: chipMouse.containsMouse
        radius: 3
        color: t.alpha(chipTone, hovered ? 0.24 : 0.12)
        border.width: 1
        border.color: t.alpha(chipTone, hovered ? 0.72 : 0.35)
        implicitHeight: 18
        implicitWidth: chipRow.implicitWidth + 12

        Behavior on color { ColorAnimation { duration: Style.duration(100) } }
        Behavior on border.color { ColorAnimation { duration: Style.duration(100) } }

        Row {
          id: chipRow
          anchors.centerIn: parent
          spacing: 4
          PlainText {
            text: health.iconFor(chip.modelData.result)
            color: chip.chipTone
            font.pixelSize: t.sizeLabel
            bold: true
          }
          PlainText {
            text: String(chip.modelData.check || "")
            color: chip.chipTone
            font.pixelSize: t.sizeLabel
            bold: true
          }
        }

        MouseArea {
          id: chipMouse
          anchors.fill: parent
          hoverEnabled: true
          acceptedButtons: Qt.NoButton
        }

        PanelToolTip {
          visible: chipMouse.containsMouse
          delay: 180
          width: 290
          // Qt centers a ToolTip with implicitWidth, the width of the text on one
          // line. A long text then moves the tooltip far from the item: use the
          // real size. Center it on the chip, but keep it inside the card.
          x: Math.max(-chip.x, Math.min((chip.width - width) / 2, chipFlow.width - chip.x - width))
          y: -height - 4
          // Draw inside the panel window. Qt 6.12 can show a ToolTip as its own
          // window, and the compositor then places it far from the item.
          popupType: Popup.Item
          fontSize: t.sizeNote + 1
          text: health.tooltipFor(chip.modelData)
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
