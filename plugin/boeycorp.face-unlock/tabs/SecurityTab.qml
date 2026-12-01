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
  function days(v) { return strings.tn("unit.days", v).arg(v) }
  function range(lo, hi) { var a = []; for (var i = lo; i <= hi; i++) a.push(i); return a }
  readonly property var cfg: fu.config
  readonly property var sys: fu.system

  SectionCard {
    title: strings.t("card.lockout")
    subtitle: strings.t("card.lockout.desc")
    StepperRow {
      label: strings.t("step.lockoutFailures")
      values: tab.range(1, 20); value: tab.cfg.lockout_failures || 5; busy: tab.fu.busy
      onChanged: function(v) { tab.fu.setConfig("lockout_failures", v) }
    }
    StepperRow {
      label: strings.t("step.lockoutLength")
      values: [30, 60, 120, 300, 600, 900, 1800, 3600]; value: tab.cfg.lockout_seconds || 300
      format: tab.seconds; busy: tab.fu.busy
      onChanged: function(v) { tab.fu.setConfig("lockout_seconds", v) }
    }
    KvRow {
      label: strings.t("kv.now")
      value: tab.fu.lockoutLeft > 0 ? strings.t("lockout.active").arg(tab.fu.clock(tab.fu.lockoutLeft)) : strings.t("lockout.none").arg(tab.fu.failures)
      tone: tab.fu.lockoutLeft > 0 ? t.warning : t.fg
    }
    Flow {
      Layout.fillWidth: true
      ActionButton { iconText: "\u{F0450}"; label: strings.t("action.clearLockout"); enabled: tab.fu.lockoutLeft > 0 || tab.fu.failures > 0; onClicked: tab.fu.run(["lockout", "clear"]) }
    }
  }

  SectionCard {
    title: strings.t("card.lockdown")
    subtitle: strings.t("card.lockdown.desc")
    KvRow { label: strings.t("kv.key"); value: "Super + Alt + L" }
    Flow {
      Layout.fillWidth: true
      ActionButton { iconText: "\u{F099D}"; red: true; label: strings.t("action.lockdownNow"); enabled: tab.fu.installed; onClicked: { tab.closeRequested(); tab.fu.run(["lock", "--panic"]) } }
    }
  }

  SectionCard {
    title: strings.t("card.photos")
    badgeText: strings.t("tag.offByDefault")
    subtitle: strings.t("card.photos.desc")
    ToggleRow {
      label: strings.t("toggle.snapshots")
      note: strings.t("toggle.snapshots.desc")
      checked: tab.cfg.snapshots === true
      busy: tab.fu.busy
      onToggled: tab.fu.setConfig("snapshots", !(tab.cfg.snapshots === true))
    }
    StepperRow {
      label: strings.t("step.snapAfter")
      values: tab.range(1, 20); value: tab.cfg.snapshot_after || 3; busy: tab.fu.busy
      onChanged: function(v) { tab.fu.setConfig("snapshot_after", v) }
    }
    StepperRow {
      label: strings.t("step.retention")
      values: [1, 7, 14, 30, 60, 90, 180, 365]; value: tab.cfg.snapshot_retention_days || 30
      format: tab.days; busy: tab.fu.busy
      onChanged: function(v) { tab.fu.setConfig("snapshot_retention_days", v) }
    }
    Flow {
      Layout.fillWidth: true
      spacing: 6
      visible: (tab.sys.recentSnapshots || []).length > 0
      Repeater {
        model: tab.sys.recentSnapshots || []
        delegate: Rectangle {
          required property var modelData
          width: 64; height: 46; radius: 4; color: t.track; clip: true
          Image { anchors.fill: parent; source: "file://" + modelData; fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize: Qt.size(128, 92) }
        }
      }
    }
    Note { visible: (tab.sys.recentSnapshots || []).length === 0; text: strings.t("photos.none") }
    Flow {
      Layout.fillWidth: true
      spacing: 6
      ActionButton { iconText: "\u{F024B}"; label: strings.t("action.openFolder"); onClicked: { tab.closeRequested(); tab.fu.run(["snapshots", "open"]) } }
      ActionButton {
        iconText: "\u{F0A7A}"; red: true; label: strings.t("action.deleteAll"); enabled: (tab.sys.snapshotCount || 0) > 0
        onClicked: { tab.closeRequested(); tab.fu.runInTerminal("read -rp 'Delete all photos? Type yes: ' a; if [[ $a == yes ]]; then face-unlock snapshots purge; else echo Cancelled.; fi") }
      }
    }
  }

  SectionCard {
    title: strings.t("card.sudo")
    badgeText: "sudo"
    danger: true
    subtitle: strings.t("card.sudo.desc")
    ToggleRow {
      label: strings.t("toggle.sudo")
      note: strings.t("toggle.sudo.desc")
      checked: tab.sys.sudoFace === true
      enabled: tab.fu.installed
      onToggled: { tab.closeRequested(); tab.fu.runInTerminal(tab.sys.sudoFace === true ? "face-unlock pam sudo off" : "face-unlock pam sudo on") }
    }
  }
}
