import QtQuick
import QtQuick.Layouts
import Quickshell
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
  readonly property var cfg: fu.config
  readonly property var sys: fu.system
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

  // Selectable camera rows: one Omarchy-styled row per camera.
  component CameraChoice: ColumnLayout {
    id: camChoice
    property string label: ""
    property string key: ""
    Layout.fillWidth: true
    spacing: 4
    PlainText { text: camChoice.label; bold: true; color: t.dim; font.pixelSize: t.sizeNote }
    ChoiceRows {
      current: String(tab.cfg[camChoice.key] || "")
      choices: tab.cameraOptions.map(function(o) { return { id: o.value, label: o.label } })
      accent: t.areaSystem
      busy: tab.fu.busy
      onPicked: function(id) { tab.fu.setConfig(camChoice.key, id) }
    }
  }

  SectionCard {
    icon: "\u{F0100}"
    title: strings.t("card.cameras")
    titleColor: t.areaSystem
    badges: [{ text: strings.t("badge.cameras").arg(tab.cameraOptions.length), tone: t.areaSystem }]
    CameraChoice { label: strings.t("camera.ir"); key: "ir_device" }
    CameraChoice { label: strings.t("camera.rgb"); key: "rgb_device" }
    KvRow {
      label: strings.t("camera.emitter")
      value: tab.sys.irEmitter === true ? strings.t("emitter.active") : strings.t("emitter.builtin")
      tone: tab.sys.irEmitter === true ? t.green : t.dim
    }
    Flow {
      Layout.fillWidth: true
      ActionButton { iconText: "\u{F0100}"; sudo: true; label: strings.t("action.testCamera"); tooltipText: strings.t("tip.testCamera"); onClicked: { tab.closeRequested(); tab.fu.runInTerminal("face-unlock camera test") } }
    }
  }

  SectionCard {
    icon: "\u{F0306}"
    title: strings.t("card.pam")
    titleColor: t.areaSystem
    badges: [
      { text: tab.fu.installed ? strings.t("badge.installed") : strings.t("badge.off"), tone: tab.fu.installed ? t.green : t.warning },
      { text: "sudo", tone: t.warning }
    ]
    KvRow { label: strings.t("pam.include"); value: tab.fu.installed ? "/etc/pam.d/face-unlock" : strings.t("notInstalled"); tone: tab.fu.installed ? t.green : t.warning }
    KvRow { label: strings.t("pam.lockStack"); value: tab.fu.installed ? strings.t("pam.usesInclude") : "–"; tone: tab.fu.installed ? t.green : t.dim }
    KvRow { label: strings.t("pam.passwordStack"); value: strings.t("pam.unchanged"); tone: t.green }
    Flow {
      Layout.fillWidth: true
      spacing: 6
      ActionButton { iconText: "\u{F012C}"; iconColor: t.green; sudo: true; label: strings.t("action.install"); tooltipText: strings.t("tip.pamInstall"); onClicked: { tab.closeRequested(); tab.fu.runInTerminal("face-unlock pam enable") } }
      ActionButton { iconText: "\u{F0A7A}"; red: true; sudo: true; label: strings.t("action.remove"); tooltipText: strings.t("tip.pamRemove"); enabled: tab.fu.installed; onClicked: { tab.closeRequested(); tab.fu.runInTerminal("face-unlock pam disable") } }
    }
  }

  SectionCard {
    icon: "\u{F033E}"
    title: strings.t("card.lockscreen")
    titleColor: t.areaSystem
    badges: [{
      text: !tab.fu.lockscreenApplied ? strings.t("badge.stock")
        : (tab.sys.lockscreenMatches === true ? strings.t("badge.matches") : strings.t("badge.outdated")),
      tone: !tab.fu.lockscreenApplied ? t.dim : (tab.sys.lockscreenMatches === true ? t.green : t.warning)
    }]
    subtitle: strings.t("card.lockscreen.desc")
    KvRow {
      label: strings.t("lock.builtFrom")
      value: !tab.fu.lockscreenApplied ? strings.t("lock.stock")
        : (tab.sys.builtFrom || "?") + " · " + (tab.sys.lockscreenMatches === true ? strings.t("lock.matches") : strings.t("lock.outdated"))
      tone: !tab.fu.lockscreenApplied ? t.dim : (tab.sys.lockscreenMatches === true ? t.green : t.warning)
    }
    KvRow {
      label: strings.t("lock.hook")
      value: tab.sys.updateHook === true ? strings.t("installed") : strings.t("notInstalled")
      tone: tab.sys.updateHook === true ? t.green : t.warning
    }
    Flow {
      Layout.fillWidth: true
      spacing: 6
      ActionButton { iconText: "\u{F0450}"; label: strings.t("action.rebuild"); tooltipText: strings.t("tip.rebuildLock"); onClicked: { tab.closeRequested(); tab.fu.runInTerminal("face-unlock lockscreen apply && omarchy restart shell") } }
      ActionButton { iconText: "\u{F033E}"; label: strings.t("action.stockLock"); tooltipText: strings.t("tip.stockLock"); enabled: tab.fu.lockscreenApplied; onClicked: { tab.closeRequested(); tab.fu.runInTerminal("face-unlock lockscreen remove && omarchy restart shell") } }
      ActionButton { iconText: "\u{F0493}"; label: strings.t("action.runSetup"); tooltipText: strings.t("tip.runSetup"); visible: tab.sys.updateHook !== true; onClicked: { tab.closeRequested(); tab.fu.runInTerminal("face-unlock setup") } }
    }
  }

  SectionCard {
    icon: "\u{F099D}"
    title: strings.t("card.pins")
    titleColor: t.areaSystem
    badges: [
      { text: tab.sys.modelsPinned === true ? strings.t("badge.pinned") : strings.t("badge.unpinned"), tone: tab.sys.modelsPinned === true ? t.green : t.warning },
      { text: "sudo", tone: t.warning }
    ]
    subtitle: strings.t("card.pins.desc")
    KvRow {
      label: strings.t("pins.label")
      value: tab.sys.modelsPinned === true ? strings.t("pins.pinned") : strings.t("pins.none")
      tone: tab.sys.modelsPinned === true ? t.green : t.warning
    }
    Flow {
      Layout.fillWidth: true
      spacing: 6
      ActionButton { iconText: "\u{F0306}"; sudo: true; label: strings.t("action.pin"); tooltipText: strings.t("tip.modelsPin"); onClicked: { tab.closeRequested(); tab.fu.runInTerminal("face-unlock models pin") } }
      ActionButton { iconText: "\u{F012C}"; iconColor: t.green; label: strings.t("action.verify"); tooltipText: strings.t("tip.modelsVerify"); enabled: tab.sys.modelsPinned === true; onClicked: { tab.closeRequested(); tab.fu.runInTerminal("face-unlock models verify") } }
    }
  }

  SectionCard {
    icon: "\u{F0493}"
    title: strings.t("card.config")
    titleColor: t.areaSystem
    badges: tab.sys.version ? [{ text: "v" + tab.sys.version, tone: t.areaSystem }] : []
    KvRow { label: strings.t("config.file"); value: "~/.config/face-unlock/config" }
    Flow {
      Layout.fillWidth: true
      spacing: 6
      ActionButton { iconText: "\u{F024B}"; label: strings.t("action.openEditor"); onClicked: { tab.closeRequested(); Quickshell.execDetached([tab.fu.omarchyBinDir + "/omarchy-launch-editor", tab.fu.home + "/.config/face-unlock/config"]) } }
      ActionButton {
        iconText: "\u{F0450}"; red: true; label: strings.t("action.reset"); tooltipText: strings.t("tip.configReset")
        onClicked: { tab.closeRequested(); tab.fu.runInTerminal("read -rp 'Reset all settings to defaults? Type yes: ' a; if [[ $a == yes ]]; then face-unlock config reset; else echo Cancelled.; fi") }
      }
    }
    Note { text: "face-unlock " + (tab.sys.version || "") + " · " + strings.t("config.threatModel") }
  }
}
