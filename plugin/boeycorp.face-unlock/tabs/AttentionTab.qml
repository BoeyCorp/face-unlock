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

  SectionCard {
    title: strings.t("card.attention")
    badgeText: strings.t("tag.offByDefault")
    subtitle: strings.t("card.attention.desc")
    ToggleRow {
      label: strings.t("toggle.attention")
      note: tab.fu.system.opencv === false ? strings.t("attention.needsOpencv") : strings.t("toggle.attention.desc")
      checked: tab.fu.attentionOn
      busy: tab.fu.busy
      enabled: tab.fu.installed && (tab.fu.enabled || tab.fu.attentionOn)
      onToggled: tab.fu.setConfig("attention", !tab.fu.attentionOn)
    }
    KvRow {
      label: strings.t("kv.now")
      value: !tab.fu.attentionOn ? strings.t("off")
        : (!tab.fu.attentionRunning ? strings.t("attention.stopped")
        : (tab.fu.present === true ? strings.t("attention.present")
        : (tab.fu.present === false ? strings.t("attention.away") : strings.t("attention.paused"))))
      tone: tab.fu.attentionRunning ? t.accent : t.dim
    }
  }

  SectionCard {
    title: strings.t("card.behavior")
    enabled: tab.fu.installed
    StepperRow {
      label: strings.t("step.away")
      values: [15, 30, 60, 120, 300, 600, 900, 1800]; value: tab.cfg.attention_away_seconds || 60
      format: tab.seconds; busy: tab.fu.busy
      onChanged: function(v) { tab.fu.setConfig("attention_away_seconds", v) }
    }
    StepperRow {
      label: strings.t("step.interval")
      values: [2, 5, 10, 15, 30, 60]; value: tab.cfg.attention_interval_seconds || 5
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
    title: strings.t("card.safety")
    Note { text: strings.t("safety.busy") }
    Note { text: strings.t("safety.locked") }
    Note { text: strings.t("safety.frames") }
  }
}
