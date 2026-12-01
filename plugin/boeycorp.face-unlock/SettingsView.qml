import QtQuick
import Quickshell
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "components"

// The content of the Face Unlock Settings window: concept 1, tabs in the
// Agent Hub style. SettingsWindow.qml puts it in a floating window.
// Every control runs a fixed `face-unlock` command. Actions that need root
// open a floating terminal, because a shell plugin cannot ask for sudo.
Rectangle {
  id: win
  color: t.bg

  property var service: null
  property string currentTab: "overview"
  signal closeRequested()

  readonly property var fu: service
  readonly property var tabs: ["overview", "unlock", "attention", "security", "system"]
  readonly property var cfg: fu ? fu.config : ({})
  readonly property var sys: fu ? fu.system : ({})

  onCurrentTabChanged: flick.contentY = 0
  onServiceChanged: if (service && !service.selftest) service.runSelftest()

  FuTheme { id: t }
  Translations { id: strings; directory: Qt.resolvedUrl("i18n") }

  function seconds(v) {
    return v >= 60 && v % 60 === 0 ? strings.t("unit.min").arg(v / 60) : strings.t("unit.s").arg(v)
  }
  function days(v) { return strings.tn("unit.days", v).arg(v) }
  function range(lo, hi) { var a = []; for (var i = lo; i <= hi; i++) a.push(i); return a }
  function baseName(path) { var s = String(path || ""); return s.substring(s.lastIndexOf("/") + 1) }

  readonly property var cameraOptions: {
    var cams = sys.cameras || []
    var out = []
    for (var i = 0; i < cams.length; i++) {
      var c = cams[i]
      out.push({ value: String(c.path), label: String(c.card).split(":")[0] + " · " + c.format + " · " + baseName(c.device) })
    }
    return out
  }

  function sensitivityIndex() {
    var s = String(sys.sensitivity || "")
    if (s === "0.75") return 0
    if (s === "0.6942") return 1
    if (s === "0.64") return 2
    return s === "unknown" || s === "" ? -1 : 3
  }

  FocusScope {
    anchors.fill: parent
    focus: true
    Keys.onPressed: function(event) {
      if (event.key === Qt.Key_Escape) { win.closeRequested(); event.accepted = true; return }
      var n = event.key - Qt.Key_1
      if (n >= 0 && n < win.tabs.length) { win.currentTab = win.tabs[n]; event.accepted = true }
    }

    Flickable {
      id: flick
      anchors.fill: parent
      anchors.margins: 14
      contentHeight: page.implicitHeight
      clip: true
      boundsBehavior: Flickable.StopAtBounds

      Column {
        id: page
        width: flick.width
        spacing: 12

        HeaderCard {
          width: parent.width
          title: strings.t("window.title")
          subtitle: fu && fu.errorText.length > 0 ? fu.errorText : strings.t("window.subtitle")
          subtitleColor: fu && fu.errorText.length > 0 ? t.urgent : t.dim
          IconButton { icon: "\u{F0450}"; onClicked: { fu.refresh(); fu.runSelftest() } }
          IconButton { icon: "\u{F0156}"; onClicked: win.closeRequested() }
        }

        // Tab bar
        Rectangle {
          width: parent.width
          height: 40
          radius: 10
          color: t.card
          Row {
            anchors.fill: parent
            anchors.margins: 4
            spacing: 2
            Repeater {
              model: win.tabs
              delegate: Rectangle {
                required property var modelData
                required property int index
                readonly property bool selected: win.currentTab === modelData
                width: (parent.width - 8) / 5
                height: parent.height
                radius: 7
                color: selected ? t.accent : (tabMouse.containsMouse ? t.card2 : "transparent")
                PlainText {
                  anchors.centerIn: parent
                  text: strings.t("tab." + modelData)
                  bold: parent.selected
                  color: parent.selected ? t.accentText : t.dim
                  font.pixelSize: t.caption + 1
                }
                MouseArea { id: tabMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: win.currentTab = modelData }
              }
            }
          }
        }

        // ------------------------------------------------------------ Overview
        Column {
          width: parent.width
          spacing: 12
          visible: win.currentTab === "overview"

          Card {
            width: parent.width
            title: strings.t("card.status")
            description: strings.t("card.status.desc")
            Row {
              width: parent.width
              spacing: 8
              readonly property real tile: (width - 24) / 4
              Kpi {
                width: parent.tile
                value: fu.state === "lockout" ? fu.clock(fu.lockoutLeft) : strings.t("kpi.state." + fu.state)
                label: strings.t("kpi.status")
                tone: fu.state === "ready" ? t.accent : (fu.state === "lockout" ? t.warning : t.dim)
              }
              Kpi { width: parent.tile; value: String((sys.profiles || []).length || (fu.enrolled ? "✓" : "0")); label: strings.t("kpi.poses") }
              Kpi { width: parent.tile; value: fu.failures + " / " + (cfg.lockout_failures || 5); label: strings.t("kpi.failures"); tone: fu.failures > 0 ? t.urgent : t.fg }
              Kpi { width: parent.tile; value: fu.attentionOn ? strings.t("on") : strings.t("off"); label: strings.t("kpi.attention"); tone: fu.attentionOn ? t.accent : t.dim }
            }
            PlainText {
              width: parent.width
              text: strings.t("status.sinceUnlock").arg(fu.newSnapshots)
              color: t.dim
              font.pixelSize: t.caption
            }
          }

          Card {
            width: parent.width
            title: strings.t("card.health")
            description: fu.selftestRunning ? strings.t("health.running")
              : (fu.selftest ? strings.t("health.result").arg(fu.selftestFails).arg(fu.selftestWarns) : strings.t("health.none"))
            Repeater {
              model: fu.selftest ? fu.selftest.checks : []
              delegate: Item {
                required property var modelData
                width: parent.width
                height: 18
                PlainText {
                  id: mark
                  width: 20
                  text: modelData.result === "PASS" ? "\u{F012C}" : (modelData.result === "WARN" ? "\u{F0026}" : "\u{F0156}")
                  color: modelData.result === "PASS" ? t.accent : (modelData.result === "WARN" ? t.warning : t.urgent)
                  font.pixelSize: t.caption + 1
                }
                PlainText { id: name; x: 24; width: 130; text: modelData.check; font.pixelSize: t.caption + 1; elide: Text.ElideRight }
                PlainText { x: 160; width: parent.width - 160; text: modelData.detail; color: t.dim; font.pixelSize: t.caption; elide: Text.ElideRight }
              }
            }
            Flow {
              width: parent.width
              spacing: 8
              ActionButton { icon: "\u{F012C}"; text: strings.t("action.runSelftest"); enabled: !fu.selftestRunning; onClicked: fu.runSelftest() }
              ActionButton { icon: "\u{F0E1E}"; text: strings.t("action.selftestTerminal"); onClicked: fu.runInTerminal("face-unlock selftest") }
            }
          }

          Card {
            width: parent.width
            title: strings.t("card.quick")
            Flow {
              width: parent.width
              spacing: 8
              ActionButton { icon: "\u{F099D}"; red: true; text: strings.t("action.lockdownNow"); enabled: fu.installed; onClicked: fu.run(["lock", "--panic"]) }
              ActionButton { icon: "\u{F0379}"; text: strings.t("action.previewLock"); onClicked: fu.run(["preview", "scanning"]) }
              ActionButton { icon: "\u{F0100}"; sudo: true; text: strings.t("action.testCamera"); onClicked: fu.runInTerminal("face-unlock camera test") }
            }
          }
        }

        // ------------------------------------------------------------ Unlock
        Column {
          width: parent.width
          spacing: 12
          visible: win.currentTab === "unlock"

          Card {
            width: parent.width
            title: strings.t("card.faceUnlock")
            CheckRow {
              label: strings.t("toggle.enabled")
              description: strings.t("toggle.enabled.desc")
              checked: fu.enabled
              busy: fu.busy
              enabled: fu.installed
              onToggled: fu.setConfig("enabled", !fu.enabled)
            }
          }

          Card {
            width: parent.width
            title: strings.t("card.timing")
            description: strings.t("card.timing.desc")
            StepperRow {
              label: strings.t("step.grace"); description: "0–10 s"
              values: win.range(0, 10); value: cfg.grace_seconds || 0; format: win.seconds; busy: fu.busy
              onChanged: function(v) { fu.setConfig("grace_seconds", v) }
            }
            StepperRow {
              label: strings.t("step.scans"); description: strings.t("step.scans.desc")
              values: win.range(1, 10); value: cfg.scan_attempts || 2; busy: fu.busy
              onChanged: function(v) { fu.setConfig("scan_attempts", v) }
            }
          }

          Card {
            width: parent.width
            title: strings.t("card.strictness")
            tag: "sudo"
            description: strings.t("card.strictness.desc").arg(sys.sensitivity || "?")
            RadioRow {
              options: [strings.t("strict.strict"), strings.t("strict.balanced"), strings.t("strict.lenient"), strings.t("strict.custom")]
              selected: win.sensitivityIndex()
              enabled: sys.howdy === true
              onPicked: function(i) {
                var cmd = ["strict", "balanced", "lenient"][i]
                fu.runInTerminal(cmd ? "face-unlock sensitivity " + cmd
                  : "read -rp 'Threshold (0.5-0.95, higher is stricter): ' v && face-unlock sensitivity \"$v\"")
              }
            }
          }

          Card {
            width: parent.width
            title: strings.t("card.faces")
            description: strings.t("card.faces.desc")
            Repeater {
              model: sys.profiles || []
              delegate: Rectangle {
                required property var modelData
                width: parent.width
                height: 28
                radius: 6
                color: t.card2
                PlainText { x: 10; anchors.verticalCenter: parent.verticalCenter; text: "#" + modelData.id; color: t.dim; font.pixelSize: t.caption }
                PlainText { x: 48; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 200; text: modelData.label; font.pixelSize: t.caption + 1; elide: Text.ElideRight }
                PlainText { anchors.right: remove.left; anchors.rightMargin: 12; anchors.verticalCenter: parent.verticalCenter; text: String(modelData.date).substring(0, 10); color: t.dim; font.pixelSize: t.caption }
                PlainText {
                  id: remove
                  anchors.right: parent.right; anchors.rightMargin: 10; anchors.verticalCenter: parent.verticalCenter
                  text: "\u{F0156}"; color: t.urgent
                  MouseArea {
                    anchors.fill: parent; anchors.margins: -4; cursorShape: Qt.PointingHandCursor
                    onClicked: fu.runInTerminal("face-unlock profiles remove " + Number(modelData.id))
                  }
                }
              }
            }
            PlainText {
              width: parent.width
              visible: (sys.profiles || []).length === 0
              text: strings.t("faces.none")
              color: t.dim
              font.pixelSize: t.caption
              wrapMode: Text.Wrap
            }
            CheckRow {
              id: poseGuide
              label: strings.t("faces.guide")
              description: sys.opencv === true ? "" : strings.t("faces.guide.missing")
              checked: sys.opencv === true
              enabled: sys.opencv === true
              onToggled: checked = !checked
            }
            Flow {
              width: parent.width
              spacing: 8
              ActionButton {
                icon: "\u{F0415}"; sudo: true; text: strings.t("action.enroll5"); enabled: sys.howdy === true
                onClicked: fu.runInTerminal(poseGuide.checked ? "face-unlock enroll" : "face-unlock enroll --no-guide")
              }
              ActionButton { icon: "\u{F0450}"; sudo: true; text: strings.t("action.refreshList"); onClicked: fu.runInTerminal("face-unlock profiles list") }
            }
          }

          Card {
            width: parent.width
            title: strings.t("card.feedback")
            CheckRow {
              label: strings.t("toggle.sounds")
              description: strings.t("toggle.sounds.desc")
              checked: cfg.sounds === true
              busy: fu.busy
              onToggled: fu.setConfig("sounds", !(cfg.sounds === true))
            }
            Flow {
              width: parent.width
              spacing: 8
              ActionButton { icon: "\u{F040A}"; text: strings.t("action.testMatch"); onClicked: fu.run(["sound", "test", "match"]) }
              ActionButton { icon: "\u{F040A}"; text: strings.t("action.testReject"); onClicked: fu.run(["sound", "test", "reject"]) }
            }
          }

          Card {
            width: parent.width
            title: strings.t("card.preview")
            description: strings.t("card.preview.desc")
            Chips {
              items: ["waiting", "scanning", "matched", "rejected", "paused", "lockout", "lockdown"]
              onPicked: function(i) { fu.run(["preview", items[i]]) }
            }
          }
        }

        // ------------------------------------------------------------ Attention
        Column {
          width: parent.width
          spacing: 12
          visible: win.currentTab === "attention"

          Card {
            width: parent.width
            title: strings.t("card.attention")
            tag: strings.t("tag.offByDefault")
            description: strings.t("card.attention.desc")
            CheckRow {
              label: strings.t("toggle.attention")
              description: sys.opencv === false ? strings.t("attention.needsOpencv") : strings.t("toggle.attention.desc")
              checked: fu.attentionOn
              busy: fu.busy
              enabled: fu.installed && (fu.enabled || fu.attentionOn)
              onToggled: fu.setConfig("attention", !fu.attentionOn)
            }
            KvRow {
              label: strings.t("kv.now")
              value: !fu.attentionOn ? strings.t("off")
                : (!fu.attentionRunning ? strings.t("attention.stopped")
                : (fu.present === true ? strings.t("attention.present")
                : (fu.present === false ? strings.t("attention.away") : strings.t("attention.paused"))))
              tone: fu.attentionRunning ? t.accent : t.dim
            }
          }

          Card {
            width: parent.width
            title: strings.t("card.behavior")
            enabled: fu.installed
            StepperRow {
              label: strings.t("step.away"); description: "15 s–30 min"
              values: [15, 30, 60, 120, 300, 600, 900, 1800]; value: cfg.attention_away_seconds || 60
              format: win.seconds; busy: fu.busy
              onChanged: function(v) { fu.setConfig("attention_away_seconds", v) }
            }
            StepperRow {
              label: strings.t("step.interval"); description: "2–60 s"
              values: [2, 5, 10, 15, 30, 60]; value: cfg.attention_interval_seconds || 5
              format: win.seconds; busy: fu.busy
              onChanged: function(v) { fu.setConfig("attention_interval_seconds", v) }
            }
            CheckRow {
              label: strings.t("toggle.battery")
              description: strings.t("toggle.battery.desc")
              checked: cfg.attention_on_battery === true
              busy: fu.busy
              onToggled: fu.setConfig("attention_on_battery", !(cfg.attention_on_battery === true))
            }
          }

          Card {
            width: parent.width
            title: strings.t("card.safety")
            PlainText { width: parent.width; text: strings.t("safety.busy"); color: t.dim; font.pixelSize: t.caption; wrapMode: Text.Wrap }
            PlainText { width: parent.width; text: strings.t("safety.locked"); color: t.dim; font.pixelSize: t.caption; wrapMode: Text.Wrap }
            PlainText { width: parent.width; text: strings.t("safety.frames"); color: t.dim; font.pixelSize: t.caption; wrapMode: Text.Wrap }
          }
        }

        // ------------------------------------------------------------ Security
        Column {
          width: parent.width
          spacing: 12
          visible: win.currentTab === "security"

          Card {
            width: parent.width
            title: strings.t("card.lockout")
            description: strings.t("card.lockout.desc")
            StepperRow {
              label: strings.t("step.lockoutFailures"); description: "1–20"
              values: win.range(1, 20); value: cfg.lockout_failures || 5; busy: fu.busy
              onChanged: function(v) { fu.setConfig("lockout_failures", v) }
            }
            StepperRow {
              label: strings.t("step.lockoutLength"); description: "30 s–60 min"
              values: [30, 60, 120, 300, 600, 900, 1800, 3600]; value: cfg.lockout_seconds || 300
              format: win.seconds; busy: fu.busy
              onChanged: function(v) { fu.setConfig("lockout_seconds", v) }
            }
            KvRow {
              label: strings.t("kv.now")
              value: fu.lockoutLeft > 0 ? strings.t("lockout.active").arg(fu.clock(fu.lockoutLeft))
                : strings.t("lockout.none").arg(fu.failures)
              tone: fu.lockoutLeft > 0 ? t.warning : t.fg
            }
            ActionButton { icon: "\u{F0450}"; text: strings.t("action.clearLockout"); enabled: fu.lockoutLeft > 0 || fu.failures > 0; onClicked: fu.run(["lockout", "clear"]) }
          }

          Card {
            width: parent.width
            title: strings.t("card.lockdown")
            description: strings.t("card.lockdown.desc")
            KvRow { label: strings.t("kv.key"); value: "Super + Alt + L" }
            ActionButton { icon: "\u{F099D}"; red: true; text: strings.t("action.lockdownNow"); enabled: fu.installed; onClicked: fu.run(["lock", "--panic"]) }
          }

          Card {
            width: parent.width
            title: strings.t("card.photos")
            tag: strings.t("tag.offByDefault")
            description: strings.t("card.photos.desc")
            CheckRow {
              label: strings.t("toggle.snapshots")
              description: strings.t("toggle.snapshots.desc")
              checked: cfg.snapshots === true
              busy: fu.busy
              onToggled: fu.setConfig("snapshots", !(cfg.snapshots === true))
            }
            StepperRow {
              label: strings.t("step.snapAfter"); description: "1–20"
              values: win.range(1, 20); value: cfg.snapshot_after || 3; busy: fu.busy
              onChanged: function(v) { fu.setConfig("snapshot_after", v) }
            }
            StepperRow {
              label: strings.t("step.retention"); description: "1–365"
              values: [1, 7, 14, 30, 60, 90, 180, 365]; value: cfg.snapshot_retention_days || 30
              format: win.days; busy: fu.busy
              onChanged: function(v) { fu.setConfig("snapshot_retention_days", v) }
            }
            Flow {
              width: parent.width
              spacing: 8
              visible: (sys.recentSnapshots || []).length > 0
              Repeater {
                model: sys.recentSnapshots || []
                delegate: Rectangle {
                  required property var modelData
                  width: 92; height: 64; radius: 6; color: t.card2; clip: true
                  Image {
                    anchors.fill: parent
                    source: "file://" + modelData
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    sourceSize: Qt.size(184, 128)
                  }
                }
              }
            }
            PlainText {
              width: parent.width
              visible: (sys.recentSnapshots || []).length === 0
              text: strings.t("photos.none")
              color: t.dim
              font.pixelSize: t.caption
            }
            Flow {
              width: parent.width
              spacing: 8
              ActionButton { icon: "\u{F024B}"; text: strings.t("action.openFolder"); onClicked: fu.run(["snapshots", "open"]) }
              ActionButton {
                icon: "\u{F0A7A}"; red: true; text: strings.t("action.deleteAll")
                enabled: (sys.snapshotCount || 0) > 0
                onClicked: fu.runInTerminal("read -rp 'Delete all photos? Type yes: ' a; if [[ $a == yes ]]; then face-unlock snapshots purge; else echo Cancelled.; fi")
              }
            }
          }

          Card {
            width: parent.width
            title: strings.t("card.sudo")
            tag: "sudo"
            danger: true
            description: strings.t("card.sudo.desc")
            CheckRow {
              label: strings.t("toggle.sudo")
              description: strings.t("toggle.sudo.desc")
              checked: sys.sudoFace === true
              enabled: fu.installed
              onToggled: fu.runInTerminal(sys.sudoFace === true ? "face-unlock pam sudo off" : "face-unlock pam sudo on")
            }
          }
        }

        // ------------------------------------------------------------ System
        Column {
          width: parent.width
          spacing: 12
          visible: win.currentTab === "system"

          Card {
            width: parent.width
            title: strings.t("card.cameras")
            Item {
              width: parent.width
              height: Math.max(irLabel.implicitHeight, irBox.height)
              Column {
                id: irLabel
                width: parent.width * 0.38
                anchors.verticalCenter: parent.verticalCenter
                PlainText { text: strings.t("camera.ir") }
                PlainText { width: parent.width; text: win.baseName(cfg.ir_device); color: t.dim; font.pixelSize: t.caption - 1; elide: Text.ElideLeft }
              }
              Dropdown {
                id: irBox
                anchors.right: parent.right
                width: parent.width * 0.6
                showLabel: false
                options: win.cameraOptions
                onChanged: function(v) { fu.setConfig("ir_device", v) }
              }
              // A Binding element, not a plain binding: Dropdown sets value
              // itself on a pick, which would break a plain binding.
              Binding { target: irBox; property: "value"; value: String(win.cfg.ir_device || "") }
            }
            Item {
              width: parent.width
              height: Math.max(rgbLabel.implicitHeight, rgbBox.height)
              Column {
                id: rgbLabel
                width: parent.width * 0.38
                anchors.verticalCenter: parent.verticalCenter
                PlainText { text: strings.t("camera.rgb") }
                PlainText { width: parent.width; text: win.baseName(cfg.rgb_device); color: t.dim; font.pixelSize: t.caption - 1; elide: Text.ElideLeft }
              }
              Dropdown {
                id: rgbBox
                anchors.right: parent.right
                width: parent.width * 0.6
                showLabel: false
                options: win.cameraOptions
                onChanged: function(v) { fu.setConfig("rgb_device", v) }
              }
              // A Binding element, not a plain binding: Dropdown sets value
              // itself on a pick, which would break a plain binding.
              Binding { target: rgbBox; property: "value"; value: String(win.cfg.rgb_device || "") }
            }
            KvRow {
              label: strings.t("camera.emitter")
              value: sys.irEmitter === true ? strings.t("emitter.active") : strings.t("emitter.inactive")
              tone: sys.irEmitter === true ? t.accent : t.warning
            }
            ActionButton { icon: "\u{F0100}"; sudo: true; text: strings.t("action.testCamera"); onClicked: fu.runInTerminal("face-unlock camera test") }
          }

          Card {
            width: parent.width
            title: strings.t("card.pam")
            tag: "sudo"
            KvRow { label: strings.t("pam.include"); value: fu.installed ? "/etc/pam.d/face-unlock · " + strings.t("installed") : strings.t("notInstalled"); tone: fu.installed ? t.accent : t.warning }
            KvRow { label: strings.t("pam.lockStack"); value: fu.installed ? "omarchy-lock-fingerprint · " + strings.t("pam.usesInclude") : "–"; tone: fu.installed ? t.accent : t.dim }
            KvRow { label: strings.t("pam.passwordStack"); value: "omarchy-lock-password · " + strings.t("pam.unchanged"); tone: t.accent }
            Flow {
              width: parent.width
              spacing: 8
              ActionButton { icon: "\u{F012C}"; sudo: true; text: strings.t("action.install"); onClicked: fu.runInTerminal("face-unlock pam enable") }
              ActionButton { icon: "\u{F0A7A}"; red: true; sudo: true; text: strings.t("action.remove"); enabled: fu.installed; onClicked: fu.runInTerminal("face-unlock pam disable") }
            }
          }

          Card {
            width: parent.width
            title: strings.t("card.lockscreen")
            description: strings.t("card.lockscreen.desc")
            KvRow {
              label: strings.t("lock.builtFrom")
              value: !fu.lockscreenApplied ? strings.t("lock.stock")
                : (sys.builtFrom || "?") + " · " + (sys.lockscreenMatches === true ? strings.t("lock.matches") : strings.t("lock.outdated"))
              tone: !fu.lockscreenApplied ? t.dim : (sys.lockscreenMatches === true ? t.accent : t.warning)
            }
            KvRow {
              label: strings.t("lock.hook")
              value: sys.updateHook === true ? strings.t("installed") : strings.t("notInstalled")
              tone: sys.updateHook === true ? t.accent : t.warning
            }
            Flow {
              width: parent.width
              spacing: 8
              ActionButton { icon: "\u{F0450}"; text: strings.t("action.rebuild"); onClicked: fu.runInTerminal("face-unlock lockscreen apply && omarchy restart shell") }
              ActionButton { icon: "\u{F033E}"; text: strings.t("action.stockLock"); enabled: fu.lockscreenApplied; onClicked: fu.runInTerminal("face-unlock lockscreen remove && omarchy restart shell") }
              ActionButton { icon: "\u{F0493}"; text: strings.t("action.runSetup"); visible: sys.updateHook !== true; onClicked: fu.runInTerminal("face-unlock setup") }
            }
          }

          Card {
            width: parent.width
            title: strings.t("card.pins")
            tag: "sudo"
            description: strings.t("card.pins.desc")
            KvRow {
              label: strings.t("pins.label")
              value: sys.modelsPinned === true ? strings.t("pins.pinned") : strings.t("pins.none")
              tone: sys.modelsPinned === true ? t.accent : t.warning
            }
            Flow {
              width: parent.width
              spacing: 8
              ActionButton { icon: "\u{F0306}"; text: strings.t("action.pin"); onClicked: fu.runInTerminal("face-unlock models pin") }
              ActionButton { icon: "\u{F012C}"; text: strings.t("action.verify"); enabled: sys.modelsPinned === true; onClicked: fu.runInTerminal("face-unlock models verify") }
            }
          }

          Card {
            width: parent.width
            title: strings.t("card.config")
            KvRow { label: strings.t("config.file"); value: String(sys.configPath || "~/.config/face-unlock/config").replace(fu.home, "~") }
            Flow {
              width: parent.width
              spacing: 8
              ActionButton { icon: "\u{F024B}"; text: strings.t("action.openEditor"); onClicked: Quickshell.execDetached(["omarchy-launch-editor", String(sys.configPath || (fu.home + "/.config/face-unlock/config"))]) }
              ActionButton {
                icon: "\u{F0450}"; red: true; text: strings.t("action.reset")
                onClicked: fu.runInTerminal("read -rp 'Reset all settings to defaults? Type yes: ' a; if [[ $a == yes ]]; then face-unlock config reset; else echo Cancelled.; fi")
              }
            }
            PlainText {
              width: parent.width
              text: "face-unlock " + (sys.version || "") + " · " + strings.t("config.threatModel")
              color: t.dim
              font.pixelSize: t.caption
              wrapMode: Text.Wrap
            }
          }
        }

        Item { width: 1; height: 4 }
      }
    }
  }
}
