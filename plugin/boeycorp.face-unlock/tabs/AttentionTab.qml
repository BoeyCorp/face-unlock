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
  readonly property var cfg: fu.config
  readonly property int awaySec: cfg.attention_away_seconds || 60
  readonly property int intervalSec: cfg.attention_interval_seconds || 5
  readonly property string attentionState: fu.attention && fu.attention.state ? String(fu.attention.state) : ""
  readonly property int lastSeen: fu.attention && fu.attention.lastSeen ? Number(fu.attention.lastSeen) || 0 : 0
  property double nowSec: Date.now() / 1000

  // Tick once per second only while attention mode is actively running and visible.
  Timer {
    interval: 1000
    repeat: true
    running: tab.visible && tab.fu !== null && tab.fu.attentionRunning
    onTriggered: tab.nowSec = Date.now() / 1000
  }

  readonly property var modeBadges: {
    if (!fu.attentionOn) return [{ text: strings.t("badge.off"), tone: t.dim }]
    var list = [{ text: strings.t("badge.on"), tone: t.green }]
    if (!fu.attentionRunning) list.push({ text: strings.t("badge.stopped"), tone: t.warning })
    else if (fu.present === true) list.push({ text: strings.t("badge.watching"), tone: t.cyan })
    else if (fu.present === false) list.push({ text: strings.t("badge.away"), tone: t.warning })
    else list.push({ text: strings.t("badge.paused"), tone: t.dim })
    return list
  }

  SectionCard {
    icon: "\u{F0420}"
    title: strings.t("card.attention")
    titleColor: t.areaAttention
    badges: tab.modeBadges
    subtitle: strings.t("card.attention.desc")

    ToggleRow {
      label: strings.t("toggle.attention")
      note: tab.fu.system.opencv === false
        ? strings.t("attention.needsOpencv")
        : strings.t("toggle.attention.interval").arg(tab.seconds(tab.intervalSec))
      checked: tab.fu.attentionOn
      busy: tab.fu.busy
      enabled: tab.fu.installed && (tab.fu.enabled || tab.fu.attentionOn)
      onToggled: tab.fu.setConfig("attention", !tab.fu.attentionOn)
    }

    PresenceIndicator {
      active: tab.fu.attentionRunning
      attentionOn: tab.fu.attentionOn
      present: tab.fu.present
      attentionState: tab.attentionState
      lastSeen: tab.lastSeen
      awaySeconds: tab.awaySec
      nowSec: tab.nowSec
    }
  }

  SectionCard {
    icon: "\u{F0437}"
    title: strings.t("card.behavior")
    titleColor: t.areaAttention
    badges: [{ text: tab.seconds(tab.awaySec) + " · " + tab.seconds(tab.intervalSec), tone: t.cyan }]
    enabled: tab.fu.installed
    StepperRow {
      label: strings.t("step.away")
      values: [15, 30, 60, 120, 300, 600, 900, 1800]; value: tab.awaySec
      format: tab.seconds; busy: tab.fu.busy
      onChanged: function(v) { tab.fu.setConfig("attention_away_seconds", v) }
    }
    StepperRow {
      label: strings.t("step.interval")
      values: [2, 5, 10, 15, 30, 60]; value: tab.intervalSec
      format: tab.seconds; busy: tab.fu.busy
      onChanged: function(v) { tab.fu.setConfig("attention_interval_seconds", v) }
    }
    ToggleRow {
      label: strings.t("toggle.battery")
      note: strings.t("toggle.battery.desc")
      checked: tab.cfg.attention_on_battery === true
      busy: tab.fu.busy
      onToggled: tab.fu.setConfig("attention_on_battery", !(tab.cfg.attention_on_battery === true))
    }
  }

  SectionCard {
    icon: "\u{F099D}"
    title: strings.t("card.safety")
    titleColor: t.areaAttention
    Note { text: strings.t("safety.busy") }
    Note { text: strings.t("safety.locked") }
    Note { text: strings.t("safety.frames") }
  }
}
