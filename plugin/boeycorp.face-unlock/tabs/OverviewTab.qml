import QtQuick
import QtQuick.Layouts
import qs.Commons
import qs.Commons as Commons
import "../components"

// Overview: status, alerts that need an action, the two main switches,
// health (self-test) and quick actions.
ColumnLayout {
  id: tab
  property var fu: null
  signal closeRequested()
  Layout.fillWidth: true
  spacing: 8
  FuTheme { id: t }
  Commons.Translations { id: strings; directory: Qt.resolvedUrl("../i18n") }

  SectionCard {
    title: strings.t("card.status")
    subtitle: strings.t("card.status.desc")
    RowLayout {
      Layout.fillWidth: true
      spacing: 6
      StatBlock {
        value: tab.fu.state === "lockout" ? tab.fu.clock(tab.fu.lockoutLeft) : strings.t("kpi.state." + tab.fu.state)
        label: tab.fu.state === "lockout" ? strings.t("kpi.lockout") : strings.t("kpi.status")
        valColor: tab.fu.state === "ready" ? t.accent : (tab.fu.state === "lockout" ? t.warning : t.dim)
      }
      StatBlock {
        value: (tab.fu.system.profiles || []).length > 0 ? String(tab.fu.system.profiles.length) : (tab.fu.enrolled ? "✓" : "0")
        label: strings.t("kpi.poses")
      }
      StatBlock {
        value: tab.fu.failures + " / " + (tab.fu.config.lockout_failures || 5)
        label: strings.t("kpi.failures")
        valColor: tab.fu.failures > 0 ? t.urgent : t.fg
      }
      StatBlock {
        value: tab.fu.newSnapshots > 0 ? String(tab.fu.newSnapshots) : (tab.fu.attentionOn ? strings.t("on") : strings.t("off"))
        label: tab.fu.newSnapshots > 0 ? strings.tn("kpi.newPhotos", tab.fu.newSnapshots) : strings.t("kpi.attention")
        valColor: tab.fu.newSnapshots > 0 ? t.urgent : (tab.fu.attentionOn ? t.accent : t.dim)
      }
    }
  }

  SectionCard {
    title: strings.t("card.alerts")
    visible: tab.fu.state === "setup" || tab.fu.state === "enroll" || tab.fu.lockoutLeft > 0
      || tab.fu.newSnapshots > 0 || tab.fu.lockscreenOutdated || tab.fu.errorText.length > 0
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
      visible: tab.fu.lockoutLeft > 0
      icon: "\u{F051F}"; tone: t.warning
      text: strings.t("alert.lockout").arg(tab.fu.clock(tab.fu.lockoutLeft)); action: strings.t("action.clear")
      onActivated: tab.fu.run(["lockout", "clear"])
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
    title: strings.t("card.quickSettings")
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
      note: strings.t("toggle.attention.short").arg(tab.fu.config.attention_away_seconds || 60)
      checked: tab.fu.attentionOn
      busy: tab.fu.busy
      enabled: tab.fu.installed && (tab.fu.enabled || tab.fu.attentionOn)
      onToggled: tab.fu.setConfig("attention", !tab.fu.attentionOn)
    }
  }

  SectionCard {
    title: strings.t("card.health")
    subtitle: tab.fu.selftestRunning ? strings.t("health.running")
      : (tab.fu.selftest ? strings.t("health.result").arg(tab.fu.selftestFails).arg(tab.fu.selftestWarns) : strings.t("health.none"))
    Repeater {
      model: tab.fu.selftest ? tab.fu.selftest.checks : []
      delegate: RowLayout {
        required property var modelData
        Layout.fillWidth: true
        spacing: 6
        PlainText {
          Layout.preferredWidth: 14
          text: modelData.result === "PASS" ? "\u{F012C}" : (modelData.result === "WARN" ? "\u{F0026}" : "\u{F0156}")
          color: modelData.result === "PASS" ? t.accent : (modelData.result === "WARN" ? t.warning : t.urgent)
        }
        PlainText { Layout.preferredWidth: 110; text: modelData.check; elide: Text.ElideRight }
        PlainText { Layout.fillWidth: true; text: modelData.detail; color: t.dim; font.pixelSize: t.sizeNote; elide: Text.ElideRight }
      }
    }
    Flow {
      Layout.fillWidth: true
      spacing: 6
      ActionButton { iconText: "\u{F012C}"; label: strings.t("action.runSelftest"); enabled: !tab.fu.selftestRunning; onClicked: tab.fu.runSelftest() }
      ActionButton { iconText: "\u{F0E1E}"; label: strings.t("action.selftestTerminal"); onClicked: { tab.closeRequested(); tab.fu.runInTerminal("face-unlock selftest") } }
    }
  }

  SectionCard {
    title: strings.t("card.quick")
    Flow {
      Layout.fillWidth: true
      spacing: 6
      ActionButton { iconText: "\u{F099D}"; red: true; label: strings.t("action.lockdownNow"); enabled: tab.fu.installed; onClicked: { tab.closeRequested(); tab.fu.run(["lock", "--panic"]) } }
      ActionButton { iconText: "\u{F0379}"; label: strings.t("action.previewLock"); onClicked: { tab.closeRequested(); tab.fu.run(["preview", "scanning"]) } }
      ActionButton { iconText: "\u{F0100}"; sudo: true; label: strings.t("action.testCamera"); onClicked: { tab.closeRequested(); tab.fu.runInTerminal("face-unlock camera test") } }
    }
  }
}
