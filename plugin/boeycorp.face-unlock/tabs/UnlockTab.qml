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
  readonly property var profiles: sys.profiles || []
  readonly property string sensitivityStr: String(sys.sensitivity || "")
  readonly property string strictPreset: {
    var known = { "0.75": "strict", "0.6942": "balanced", "0.64": "lenient" }
    if (known[sensitivityStr]) return known[sensitivityStr]
    if (sensitivityStr !== "" && sensitivityStr !== "unknown") return "custom"
    return ""
  }
  readonly property color presetTone: {
    if (strictPreset === "strict") return t.urgent
    if (strictPreset === "balanced") return t.warning
    if (strictPreset === "lenient") return t.green
    return t.accent
  }
  readonly property string presetBadgeText: {
    if (strictPreset === "strict") return strings.t("badge.strict")
    if (strictPreset === "balanced") return strings.t("badge.balanced")
    if (strictPreset === "lenient") return strings.t("badge.lenient")
    if (strictPreset === "custom") return strings.t("badge.custom")
    return "?"
  }
  readonly property int graceSec: cfg.grace_seconds || 0
  readonly property int scanCount: cfg.scan_attempts || 2

  function pickStrictness(id) {
    tab.closeRequested()
    tab.fu.runInTerminal(id !== "custom" ? "face-unlock sensitivity " + id
      : "read -rp 'Threshold (0.5-0.95, higher is stricter): ' v && face-unlock sensitivity \"$v\"")
  }

  SectionCard {
    icon: "\u{F0C7B}"
    title: strings.t("card.faceUnlock")
    titleColor: t.areaUnlock
    badges: [{ text: tab.fu.enabled ? strings.t("badge.on") : strings.t("badge.off"), tone: tab.fu.enabled ? t.green : t.dim }]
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
    icon: "\u{F0954}"
    title: strings.t("card.timing")
    titleColor: t.areaUnlock
    badges: [{ text: tab.seconds(tab.graceSec) + " · " + strings.tn("badge.scans", tab.scanCount).arg(tab.scanCount), tone: t.cyan }]
    StepperRow {
      label: strings.t("step.grace")
      values: tab.range(0, 10); value: tab.graceSec; format: tab.seconds; busy: tab.fu.busy
      onChanged: function(v) { tab.fu.setConfig("grace_seconds", v) }
    }
    StepperRow {
      label: strings.t("step.scans")
      values: tab.range(1, 10); value: tab.scanCount; busy: tab.fu.busy
      onChanged: function(v) { tab.fu.setConfig("scan_attempts", v) }
    }
    Note { text: strings.t("step.scans.desc") }
  }

  SectionCard {
    icon: "\u{F062E}"
    title: strings.t("card.strictness")
    titleColor: t.areaUnlock
    badges: [
      { text: tab.presetBadgeText, tone: tab.presetTone },
      { text: "sudo", tone: t.warning }
    ]

    StrictnessSlider {
      sensitivity: tab.sensitivityStr
    }

    Note { text: strings.t("strict.hint") }

    Flow {
      Layout.fillWidth: true
      spacing: 4
      ActionButton {
        iconText: tab.strictPreset === "strict" ? "◉" : "○"
        iconColor: tab.strictPreset === "strict" ? t.urgent : t.accent
        active: tab.strictPreset === "strict"
        label: strings.t("strict.strictShort")
        tooltipText: strings.t("tip.strictness").arg("face-unlock sensitivity strict")
        enabled: tab.sys.howdy === true
        onClicked: tab.pickStrictness("strict")
      }
      ActionButton {
        iconText: tab.strictPreset === "balanced" ? "◉" : "○"
        iconColor: tab.strictPreset === "balanced" ? t.warning : t.accent
        active: tab.strictPreset === "balanced"
        label: strings.t("strict.balancedShort")
        tooltipText: strings.t("tip.strictness").arg("face-unlock sensitivity balanced")
        enabled: tab.sys.howdy === true
        onClicked: tab.pickStrictness("balanced")
      }
      ActionButton {
        iconText: tab.strictPreset === "lenient" ? "◉" : "○"
        iconColor: tab.strictPreset === "lenient" ? t.green : t.accent
        active: tab.strictPreset === "lenient"
        label: strings.t("strict.lenientShort")
        tooltipText: strings.t("tip.strictness").arg("face-unlock sensitivity lenient")
        enabled: tab.sys.howdy === true
        onClicked: tab.pickStrictness("lenient")
      }
      ActionButton {
        iconText: tab.strictPreset === "custom" ? "◉" : "○"
        iconColor: tab.strictPreset === "custom" ? t.accent : t.dim
        active: tab.strictPreset === "custom"
        label: strings.t("strict.custom")
        tooltipText: strings.t("tip.strictness").arg("face-unlock sensitivity <0.5–0.95>")
        enabled: tab.sys.howdy === true
        onClicked: tab.pickStrictness("custom")
      }
    }
  }

  SectionCard {
    icon: "\u{F0C7B}"
    title: strings.t("card.faces")
    titleColor: t.areaUnlock
    badges: [{ text: strings.t("badge.poses").arg(tab.profiles.length), tone: tab.profiles.length >= 5 ? t.accent : t.warning }]

    PoseMap {
      visible: tab.profiles.length > 0
      profiles: tab.profiles
      onRemoveRequested: function(profileId) {
        tab.closeRequested()
        tab.fu.runInTerminal("face-unlock profiles remove " + profileId)
      }
    }

    Note { visible: tab.profiles.length === 0; text: strings.t("faces.none") }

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
        tooltipText: strings.t("tip.enroll").arg(poseGuide.checked ? "face-unlock enroll" : "face-unlock enroll --no-guide")
        onClicked: { tab.closeRequested(); tab.fu.runInTerminal(poseGuide.checked ? "face-unlock enroll" : "face-unlock enroll --no-guide") }
      }
      ActionButton { iconText: "\u{F0450}"; sudo: true; label: strings.t("action.refreshList"); tooltipText: strings.t("tip.refreshList"); onClicked: { tab.closeRequested(); tab.fu.runInTerminal("face-unlock profiles list") } }
    }
  }

  SectionCard {
    icon: "\u{F057E}"
    title: strings.t("card.feedback")
    titleColor: t.areaUnlock
    badges: [{ text: tab.cfg.sounds === true ? strings.t("badge.soundOn") : strings.t("badge.muted"), tone: tab.cfg.sounds === true ? t.green : t.dim }]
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
      ActionButton { iconText: "\u{F040A}"; iconColor: t.green; label: strings.t("action.testMatch"); onClicked: tab.fu.run(["sound", "test", "match"]) }
      ActionButton { iconText: "\u{F040A}"; iconColor: t.urgent; label: strings.t("action.testReject"); onClicked: tab.fu.run(["sound", "test", "reject"]) }
    }
  }

  SectionCard {
    icon: "\u{F0379}"
    title: strings.t("card.preview")
    titleColor: t.areaUnlock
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
