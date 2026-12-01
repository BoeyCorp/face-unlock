import QtQuick
import QtQuick.Layouts
import qs.Commons
import qs.Commons as Commons
import "../components"

ColumnLayout {
  id: tab
  property var fu: null
  signal closeRequested()
  Layout.fillWidth: true
  spacing: 8
  FuTheme { id: t }
  Commons.Translations { id: strings; directory: Qt.resolvedUrl("../i18n") }

  function seconds(v) { return v >= 60 && v % 60 === 0 ? strings.t("unit.min").arg(v / 60) : strings.t("unit.s").arg(v) }
  function range(lo, hi) { var a = []; for (var i = lo; i <= hi; i++) a.push(i); return a }
  readonly property var cfg: fu.config
  readonly property var sys: fu.system

  SectionCard {
    title: strings.t("card.faceUnlock")
    ToggleRow {
      label: strings.t("toggle.enabled")
      note: strings.t("toggle.enabled.desc")
      checked: tab.fu.enabled
      busy: tab.fu.busy
      enabled: tab.fu.installed
      onToggled: tab.fu.setConfig("enabled", !tab.fu.enabled)
    }
  }

  SectionCard {
    title: strings.t("card.timing")
    subtitle: strings.t("card.timing.desc")
    StepperRow {
      label: strings.t("step.grace")
      values: tab.range(0, 10); value: tab.cfg.grace_seconds || 0; format: tab.seconds; busy: tab.fu.busy
      onChanged: function(v) { tab.fu.setConfig("grace_seconds", v) }
    }
    StepperRow {
      label: strings.t("step.scans")
      values: tab.range(1, 10); value: tab.cfg.scan_attempts || 2; busy: tab.fu.busy
      onChanged: function(v) { tab.fu.setConfig("scan_attempts", v) }
    }
    Note { text: strings.t("step.scans.desc") }
  }

  SectionCard {
    title: strings.t("card.strictness")
    badgeText: "sudo"
    subtitle: strings.t("card.strictness.desc").arg(tab.sys.sensitivity || "?")
    ChoiceRows {
      enabled: tab.sys.howdy === true
      current: ({ "0.75": "strict", "0.6942": "balanced", "0.64": "lenient" })[String(tab.sys.sensitivity || "")]
        || (tab.sys.sensitivity && tab.sys.sensitivity !== "unknown" ? "custom" : "")
      choices: [
        { id: "strict", label: strings.t("strict.strict") },
        { id: "balanced", label: strings.t("strict.balanced") },
        { id: "lenient", label: strings.t("strict.lenient") },
        { id: "custom", label: strings.t("strict.custom") }
      ]
      onPicked: function(id) {
        tab.closeRequested()
        tab.fu.runInTerminal(id !== "custom" ? "face-unlock sensitivity " + id
          : "read -rp 'Threshold (0.5-0.95, higher is stricter): ' v && face-unlock sensitivity \"$v\"")
      }
    }
  }

  SectionCard {
    title: strings.t("card.faces")
    subtitle: strings.t("card.faces.desc")
    Repeater {
      model: tab.sys.profiles || []
      delegate: Rectangle {
        required property var modelData
        Layout.fillWidth: true
        implicitHeight: 24
        radius: 3
        color: t.track
        RowLayout {
          anchors.fill: parent
          anchors.leftMargin: 8
          anchors.rightMargin: 8
          spacing: 8
          PlainText { text: "#" + modelData.id; color: t.dim; font.pixelSize: t.sizeNote }
          PlainText { Layout.fillWidth: true; text: modelData.label; elide: Text.ElideRight }
          PlainText { text: String(modelData.date).substring(0, 10); color: t.dim; font.pixelSize: t.sizeNote }
          PlainText {
            text: "\u{F0156}"; color: t.urgent
            MouseArea {
              anchors.fill: parent; anchors.margins: -4; cursorShape: Qt.PointingHandCursor
              onClicked: { tab.closeRequested(); tab.fu.runInTerminal("face-unlock profiles remove " + Number(modelData.id)) }
            }
          }
        }
      }
    }
    Note { visible: (tab.sys.profiles || []).length === 0; text: strings.t("faces.none") }
    ToggleRow {
      id: poseGuide
      label: strings.t("faces.guide")
      note: tab.sys.opencv === true ? "" : strings.t("faces.guide.missing")
      checked: tab.sys.opencv === true
      enabled: tab.sys.opencv === true
      onToggled: checked = !checked
    }
    Flow {
      Layout.fillWidth: true
      spacing: 6
      ActionButton {
        iconText: "\u{F0415}"; sudo: true; label: strings.t("action.enroll5"); enabled: tab.sys.howdy === true
        onClicked: { tab.closeRequested(); tab.fu.runInTerminal(poseGuide.checked ? "face-unlock enroll" : "face-unlock enroll --no-guide") }
      }
      ActionButton { iconText: "\u{F0450}"; sudo: true; label: strings.t("action.refreshList"); onClicked: { tab.closeRequested(); tab.fu.runInTerminal("face-unlock profiles list") } }
    }
  }

  SectionCard {
    title: strings.t("card.feedback")
    ToggleRow {
      label: strings.t("toggle.sounds")
      note: strings.t("toggle.sounds.desc")
      checked: tab.cfg.sounds === true
      busy: tab.fu.busy
      onToggled: tab.fu.setConfig("sounds", !(tab.cfg.sounds === true))
    }
    Flow {
      Layout.fillWidth: true
      spacing: 6
      ActionButton { iconText: "\u{F040A}"; label: strings.t("action.testMatch"); onClicked: tab.fu.run(["sound", "test", "match"]) }
      ActionButton { iconText: "\u{F040A}"; label: strings.t("action.testReject"); onClicked: tab.fu.run(["sound", "test", "reject"]) }
    }
  }

  SectionCard {
    title: strings.t("card.preview")
    subtitle: strings.t("card.preview.desc")
    Flow {
      Layout.fillWidth: true
      spacing: 6
      Repeater {
        model: ["waiting", "scanning", "matched", "rejected", "paused", "lockout", "lockdown"]
        delegate: ActionButton {
          required property var modelData
          label: modelData
          onClicked: { tab.closeRequested(); tab.fu.run(["preview", modelData]) }
        }
      }
    }
  }
}
