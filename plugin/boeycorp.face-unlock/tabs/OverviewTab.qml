import QtQuick
import QtQuick.Layouts
import qs.Commons
import qs.Commons as Commons
import "../components"

// Overview: status hero + stats, alerts, lockout meter, quick settings,
// health summary with chips, and quick actions.
ColumnLayout {
  id: tab
  property var fu: null
  signal closeRequested()
  Layout.fillWidth: true
  spacing: 8
  FuTheme { id: t }
  Commons.Translations { id: strings; directory: Qt.resolvedUrl("../i18n") }

  function seconds(v) { return v >= 60 && v % 60 === 0 ? strings.t("unit.min").arg(v / 60) : strings.t("unit.s").arg(v) }

  readonly property var cfg: fu.config
  readonly property int lockoutLimit: cfg.lockout_failures || 5
  readonly property int lockoutTotal: cfg.lockout_seconds || 300
  readonly property int poseCount: (fu.system.profiles || []).length

  readonly property color heroTone: {
    if (fu.lockdown) return t.urgent
    switch (fu.state) {
    case "ready": return t.green
    case "lockout": return t.warning
    case "paused": return t.dim
    case "missing": return t.urgent
    default: return t.warning
    }
  }
  readonly property string heroIcon: {
    if (fu.lockdown) return "\u{F099D}"
    switch (fu.state) {
    case "ready": return "\u{F0C7B}"
    case "lockout": return "\u{F051F}"
    case "paused": return "\u{F05F9}"
    case "missing": return "\u{F0156}"
    default: return "\u{F0026}"
    }
  }
  readonly property string heroTitle: fu.lockdown ? strings.t("hero.lockdown") : strings.t("kpi.state." + fu.state)
  readonly property string heroDesc: {
    if (fu.lockdown) return strings.t("hero.lockdown.desc")
    switch (fu.state) {
    case "ready": return strings.t("hero.ready.desc")
    case "lockout": return strings.t("hero.lockout.desc").arg(fu.failures).arg(fu.clock(fu.lockoutLeft))
    case "paused": return strings.t("hero.paused.desc")
    case "setup": return strings.t("hero.setup.desc")
    case "enroll": return strings.t("hero.enroll.desc")
    default: return strings.t("hero.missing.desc")
    }
  }
  readonly property var statusBadges: {
    if (fu.lockdown) return [{ text: strings.t("badge.lockdown"), tone: t.urgent }]
    switch (fu.state) {
    case "ready": return [{ text: strings.t("badge.on"), tone: t.green }]
    case "lockout": return [{ text: strings.t("badge.lockout"), tone: t.warning }]
    case "paused": return [{ text: strings.t("badge.off"), tone: t.dim }]
    case "missing": return [{ text: strings.t("badge.missing"), tone: t.urgent }]
    default: return [{ text: strings.t("badge.setup"), tone: t.warning }]
    }
  }
  readonly property var lockoutBadges: {
    if (fu.lockoutLeft > 0) return [{ text: fu.clock(fu.lockoutLeft), tone: t.warning }]
    if (fu.failures > 0) return [{ text: fu.failures + "/" + lockoutLimit, tone: t.areaSecurity }]
    return [{ text: strings.t("badge.clear"), tone: t.green }]
  }
  readonly property var healthBadges: {
    if (fu.selftestTotal <= 0) return []
    var tone = fu.selftestFails > 0 ? t.urgent : (fu.selftestWarns > 0 ? t.warning : t.green)
    return [{ text: fu.selftestPasses + "/" + fu.selftestTotal, tone: tone }]
  }

  SectionCard {
    icon: "\u{F0C7B}"
    title: strings.t("card.status")
    titleColor: t.areaOverview
    badges: tab.statusBadges

    StatusHero {
      tone: tab.heroTone
      icon: tab.heroIcon
      title: tab.heroTitle
      subtitle: tab.heroDesc
    }

    RowLayout {
      Layout.fillWidth: true
      spacing: 6
      StatBlock {
        value: tab.poseCount > 0 ? String(tab.poseCount) : (tab.fu.enrolled ? "✓" : "0")
        label: strings.t("kpi.poses")
        valColor: t.accent
      }
      StatBlock {
        value: tab.fu.failures + " / " + tab.lockoutLimit
        label: strings.t("kpi.failures")
        valColor: tab.fu.failures > 0 ? t.urgent : t.green
      }
      StatBlock {
        value: tab.fu.newSnapshots > 0 ? String(tab.fu.newSnapshots) : (tab.fu.attentionOn ? strings.t("on") : strings.t("off"))
        label: tab.fu.newSnapshots > 0 ? strings.tn("kpi.newPhotos", tab.fu.newSnapshots) : strings.t("kpi.attention")
        valColor: tab.fu.newSnapshots > 0 ? t.urgent : (tab.fu.attentionOn ? t.cyan : t.dim)
      }
      StatBlock {
        value: tab.seconds(tab.cfg.grace_seconds || 0)
        label: strings.t("kpi.grace")
        valColor: t.cyan
      }
    }
  }

  SectionCard {
    icon: "\u{F0026}"
    title: strings.t("card.alerts")
    titleColor: t.warning
    visible: tab.fu.state === "missing" || tab.fu.state === "setup" || tab.fu.state === "enroll"
      || tab.fu.newSnapshots > 0 || tab.fu.lockscreenOutdated || tab.fu.errorText.length > 0
    AlertRow {
      visible: tab.fu.state === "missing"
      icon: "\u{F01DA}"; tone: t.urgent
      text: strings.t("alert.missing"); action: strings.t("action.install")
      onActivated: {
        tab.closeRequested()
        tab.fu.runInTerminal("if [ -x \"$HOME/.config/omarchy/plugins/boeycorp.face-unlock/install.sh\" ]; then \"$HOME/.config/omarchy/plugins/boeycorp.face-unlock/install.sh\"; else echo \"Run ./install.sh from the face-unlock repository.\"; fi")
      }
    }
    AlertRow {
      visible: tab.fu.state === "setup"
      icon: "\u{F0026}"; tone: t.warning
      text: strings.t("alert.setup"); action: strings.t("action.setUp")
      onActivated: { tab.closeRequested(); tab.fu.runInTerminal("face-unlock setup && face-unlock pam enable") }
    }
    AlertRow {
      visible: tab.fu.state === "enroll"
      icon: "\u{F0026}"; tone: t.warning
      text: strings.t("alert.enroll"); action: strings.t("action.enroll")
      onActivated: { tab.closeRequested(); tab.fu.runInTerminal("face-unlock enroll") }
    }
    AlertRow {
      visible: tab.fu.newSnapshots > 0
      icon: "\u{F02E9}"; tone: t.urgent
      text: strings.tn("alert.photos", tab.fu.newSnapshots).arg(tab.fu.newSnapshots); action: strings.t("action.view")
      onActivated: { tab.closeRequested(); tab.fu.run(["snapshots", "open"]) }
    }
    AlertRow {
      visible: tab.fu.lockscreenOutdated
      icon: "\u{F0450}"; tone: t.warning
      text: strings.t("alert.lockscreen"); action: strings.t("action.rebuild")
      onActivated: { tab.closeRequested(); tab.fu.runInTerminal("face-unlock lockscreen apply && omarchy restart shell") }
    }
    Note { visible: tab.fu.errorText.length > 0; text: tab.fu.errorText; color: t.urgent }
  }

  SectionCard {
    icon: "\u{F051F}"
    title: strings.t("card.lockout")
    titleColor: t.areaSecurity
    badges: tab.lockoutBadges

    LockoutBar {
      failures: tab.fu.failures
      limit: tab.lockoutLimit
      lockoutLeft: tab.fu.lockoutLeft
      lockoutTotal: tab.lockoutTotal
      clockText: tab.fu.clock(tab.fu.lockoutLeft)
      lengthLabel: tab.seconds(tab.lockoutTotal)
    }

    Flow {
      visible: tab.fu.lockoutLeft > 0 || tab.fu.failures > 0
      Layout.fillWidth: true
      spacing: 6
      ActionButton {
        iconText: "\u{F0450}"
        label: strings.t("action.clearLockout")
        onClicked: tab.fu.run(["lockout", "clear"])
      }
    }
  }

  SectionCard {
    icon: "\u{F062E}"
    title: strings.t("card.quickSettings")
    titleColor: t.areaUnlock
    ToggleRow {
      label: strings.t("toggle.enabled")
      note: strings.t("toggle.enabled.short")
      checked: tab.fu.enabled
      busy: tab.fu.busy
      enabled: tab.fu.installed
      onToggled: tab.fu.setConfig("enabled", !tab.fu.enabled)
    }
    ToggleRow {
      label: strings.t("toggle.attention")
      note: strings.t("toggle.attention.short").arg(tab.cfg.attention_away_seconds || 60)
      checked: tab.fu.attentionOn
      busy: tab.fu.busy
      enabled: tab.fu.installed && (tab.fu.enabled || tab.fu.attentionOn)
      onToggled: tab.fu.setConfig("attention", !tab.fu.attentionOn)
    }
  }

  SectionCard {
    icon: "\u{F05F6}"
    title: strings.t("card.health")
    titleColor: t.green
    badges: tab.healthBadges

    Note {
      visible: tab.fu.selftestTotal === 0
      text: tab.fu.selftestRunning ? strings.t("health.running") : strings.t("health.none")
    }

    HealthSummary {
      visible: tab.fu.selftestTotal > 0
      checks: tab.fu.selftest ? tab.fu.selftest.checks : []
    }

    Flow {
      Layout.fillWidth: true
      spacing: 6
      ActionButton { iconText: "\u{F012C}"; iconColor: t.green; label: strings.t("action.runSelftest"); enabled: !tab.fu.selftestRunning; onClicked: tab.fu.runSelftest() }
      ActionButton { iconText: "\u{F0E1E}"; label: strings.t("action.selftestTerminal"); tooltipText: strings.t("tip.selftestTerminal"); onClicked: { tab.closeRequested(); tab.fu.runInTerminal("face-unlock selftest") } }
    }
  }

  SectionCard {
    icon: "\u{F099D}"
    title: strings.t("card.quick")
    titleColor: t.areaOverview
    Flow {
      Layout.fillWidth: true
      spacing: 6
      ActionButton { iconText: "\u{F099D}"; red: true; label: strings.t("action.lockdownNow"); enabled: tab.fu.installed; onClicked: { tab.closeRequested(); tab.fu.run(["lock", "--panic"]) } }
      ActionButton { iconText: "\u{F0379}"; label: strings.t("action.previewLock"); onClicked: { tab.closeRequested(); tab.fu.run(["preview", "scanning"]) } }
      ActionButton { iconText: "\u{F0100}"; sudo: true; label: strings.t("action.testCamera"); tooltipText: strings.t("tip.testCamera"); onClicked: { tab.closeRequested(); tab.fu.runInTerminal("face-unlock camera test") } }
    }
  }
}
