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
  readonly property int lockoutLimit: cfg.lockout_failures || 5
  readonly property int lockoutTotal: cfg.lockout_seconds || 300

  SectionCard {
    icon: "\u{F051F}"
    title: strings.t("card.lockout")
    titleColor: t.areaSecurity
    badges: [{ text: tab.lockoutLimit + " → " + tab.seconds(tab.lockoutTotal), tone: t.areaSecurity }]
    subtitle: strings.t("card.lockout.desc")

    LockoutBar {
      failures: tab.fu.failures
      limit: tab.lockoutLimit
      lockoutLeft: tab.fu.lockoutLeft
      lockoutTotal: tab.lockoutTotal
      clockText: tab.fu.clock(tab.fu.lockoutLeft)
      lengthLabel: tab.seconds(tab.lockoutTotal)
    }

    StepperRow {
      label: strings.t("step.lockoutFailures")
      values: tab.range(1, 20); value: tab.lockoutLimit; busy: tab.fu.busy
      onChanged: function(v) { tab.fu.setConfig("lockout_failures", v) }
    }
    StepperRow {
      label: strings.t("step.lockoutLength")
      values: [30, 60, 120, 300, 600, 900, 1800, 3600]; value: tab.lockoutTotal
      format: tab.seconds; busy: tab.fu.busy
      onChanged: function(v) { tab.fu.setConfig("lockout_seconds", v) }
    }
    Flow {
      visible: tab.fu.lockoutLeft > 0 || tab.fu.failures > 0
      Layout.fillWidth: true
      ActionButton { iconText: "\u{F0450}"; label: strings.t("action.clearLockout"); onClicked: tab.fu.run(["lockout", "clear"]) }
    }
  }

  SectionCard {
    icon: "\u{F099D}"
    title: strings.t("card.lockdown")
    titleColor: t.areaSecurity
    badges: [{ text: tab.fu.lockdown ? strings.t("badge.active") : strings.t("badge.ready"), tone: tab.fu.lockdown ? t.urgent : t.green }]
    subtitle: strings.t("card.lockdown.desc")
    KvRow { label: strings.t("kv.key"); value: "Super + Alt + L" }
    Flow {
      Layout.fillWidth: true
      ActionButton { iconText: "\u{F099D}"; red: true; label: strings.t("action.lockdownNow"); enabled: tab.fu.installed; onClicked: { tab.closeRequested(); tab.fu.run(["lock", "--panic"]) } }
    }
  }

  SectionCard {
    icon: "\u{F02E9}"
    title: strings.t("card.photos")
    titleColor: t.areaSecurity
    badges: [{ text: tab.cfg.snapshots === true ? strings.t("badge.on") : strings.t("badge.off"), tone: tab.cfg.snapshots === true ? t.green : t.dim }]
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
        tooltipText: strings.t("tip.deletePhotos")
        onClicked: { tab.closeRequested(); tab.fu.runInTerminal("read -rp 'Delete all photos? Type yes: ' a; if [[ $a == yes ]]; then face-unlock snapshots purge; else echo Cancelled.; fi") }
      }
    }
  }

  SectionCard {
    icon: "\u{F0306}"
    title: strings.t("card.sudo")
    titleColor: t.urgent
    danger: true
    badges: [
      { text: tab.sys.sudoFace === true ? strings.t("badge.on") : strings.t("badge.off"), tone: tab.sys.sudoFace === true ? t.urgent : t.dim },
      { text: "sudo", tone: t.warning }
    ]
    subtitle: strings.t("card.sudo.desc")
    ToggleRow {
      label: strings.t("toggle.sudo")
      note: strings.t("toggle.sudo.desc")
      checked: tab.sys.sudoFace === true
      enabled: tab.fu.installed
      onToggled: { tab.closeRequested(); tab.fu.runInTerminal(tab.sys.sudoFace === true ? "face-unlock pam sudo off" : "face-unlock pam sudo on") }
    }
    Flow {
      Layout.fillWidth: true
      spacing: 6
      ActionButton {
        iconText: "\u{F0379}"
        label: strings.t("action.previewSudo")
        tooltipText: strings.t("tip.previewSudo")
        onClicked: { tab.closeRequested(); tab.fu.previewSudo() }
      }
    }
  }
}
