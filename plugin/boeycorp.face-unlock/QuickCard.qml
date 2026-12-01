import QtQuick
import qs.Commons
import qs.Commons as Commons
import "components"

// The small card that opens from the bar icon: status, alerts that need an
// action, the two main switches, and a button to the full settings window.
Column {
  id: card
  property var fu: null
  property string statusText: ""
  signal closeRequested()
  signal settingsRequested(string tab)

  spacing: 12
  FuTheme { id: t }
  Translations { id: strings; directory: Qt.resolvedUrl("i18n") }


  HeaderCard {
    width: parent.width
    title: strings.t("title")
    subtitle: card.statusText
    subtitleColor: fu.state === "lockout" ? t.warning : t.dim
    IconButton { icon: "\u{F012C}"; onClicked: { card.closeRequested(); fu.runInTerminal("face-unlock selftest") } }
    IconButton { icon: "\u{F0493}"; onClicked: card.settingsRequested("overview") }
  }

  // Status tiles
  Card {
    width: parent.width
    Row {
      width: parent.width
      spacing: 8
      readonly property real tile: (width - 16) / 3
      Kpi {
        width: parent.tile
        value: fu.state === "lockout" ? fu.clock(fu.lockoutLeft) : strings.t("kpi.state." + fu.state)
        label: fu.state === "lockout" ? strings.t("kpi.lockout") : strings.t("kpi.status")
        tone: fu.state === "ready" ? t.accent : (fu.state === "lockout" ? t.warning : t.dim)
      }
      Kpi {
        width: parent.tile
        value: fu.failures + " / " + (fu.config.lockout_failures || 5)
        label: strings.t("kpi.failures")
        tone: fu.failures > 0 ? t.urgent : t.fg
      }
      Kpi {
        width: parent.tile
        value: fu.newSnapshots > 0 ? String(fu.newSnapshots) : (fu.attentionOn ? strings.t("on") : strings.t("off"))
        label: fu.newSnapshots > 0 ? strings.tn("kpi.newPhotos", fu.newSnapshots) : strings.t("kpi.attention")
        tone: fu.newSnapshots > 0 ? t.urgent : (fu.attentionOn ? t.accent : t.dim)
      }
    }
  }

  // Alerts: only things that need an action.
  Card {
    width: parent.width
    visible: fu.state === "setup" || fu.state === "enroll" || fu.lockoutLeft > 0
      || fu.newSnapshots > 0 || fu.lockscreenOutdated || fu.errorText.length > 0

    AlertRow {
      visible: fu.state === "setup"
      icon: "\u{F0026}"; tone: t.warning
      text: strings.t("alert.setup")
      action: strings.t("action.setUp")
      onActivated: { card.closeRequested(); fu.runInTerminal("face-unlock setup && face-unlock pam enable") }
    }
    AlertRow {
      visible: fu.state === "enroll"
      icon: "\u{F0026}"; tone: t.warning
      text: strings.t("alert.enroll")
      action: strings.t("action.enroll")
      onActivated: { card.closeRequested(); fu.runInTerminal("face-unlock enroll") }
    }
    AlertRow {
      visible: fu.lockoutLeft > 0
      icon: "\u{F051F}"; tone: t.warning
      text: strings.t("alert.lockout").arg(fu.clock(fu.lockoutLeft))
      action: strings.t("action.clear")
      onActivated: fu.run(["lockout", "clear"])
    }
    AlertRow {
      visible: fu.newSnapshots > 0
      icon: "\u{F02E9}"; tone: t.urgent
      text: strings.tn("alert.photos", fu.newSnapshots).arg(fu.newSnapshots)
      action: strings.t("action.view")
      onActivated: { card.closeRequested(); fu.run(["snapshots", "open"]) }
    }
    AlertRow {
      visible: fu.lockscreenOutdated
      icon: "\u{F0450}"; tone: t.warning
      text: strings.t("alert.lockscreen")
      action: strings.t("action.rebuild")
      onActivated: { card.closeRequested(); fu.runInTerminal("face-unlock lockscreen apply && omarchy restart shell") }
    }
    PlainText {
      width: parent.width
      visible: fu.errorText.length > 0
      text: fu.errorText
      color: t.urgent
      font.pixelSize: t.caption
      wrapMode: Text.Wrap
    }
  }

  // The two main switches
  Card {
    width: parent.width
    CheckRow {
      label: strings.t("toggle.enabled")
      description: strings.t("toggle.enabled.short")
      checked: fu.enabled
      busy: fu.busy
      enabled: fu.installed
      onToggled: fu.setConfig("enabled", !fu.enabled)
    }
    CheckRow {
      label: strings.t("toggle.attention")
      description: strings.t("toggle.attention.short").arg(fu.config.attention_away_seconds || 60)
      checked: fu.attentionOn
      busy: fu.busy
      enabled: fu.installed && (fu.enabled || fu.attentionOn)
      onToggled: fu.setConfig("attention", !fu.attentionOn)
    }
  }

  Card {
    width: parent.width
    Flow {
      width: parent.width
      spacing: 8
      ActionButton {
        icon: "\u{F099D}"; red: true
        text: strings.t("action.lockdown")
        enabled: fu.installed
        onClicked: { card.closeRequested(); fu.run(["lock", "--panic"]) }
      }
      ActionButton {
        icon: "\u{F0379}"
        text: strings.t("action.preview")
        onClicked: { card.closeRequested(); fu.run(["preview", "scanning"]) }
      }
      ActionButton {
        icon: "\u{F0493}"
        text: strings.t("action.allSettings")
        onClicked: card.settingsRequested("overview")
      }
    }
  }

  // An alert line with one action button.
  component AlertRow: Item {
    id: alert
    property string icon: ""
    property color tone: t.warning
    property string text: ""
    property string action: ""
    signal activated()
    width: parent ? parent.width : 300
    implicitHeight: visible ? Math.max(alertText.implicitHeight, alertButton.implicitHeight) : 0
    height: implicitHeight
    PlainText {
      id: alertIcon
      anchors.verticalCenter: parent.verticalCenter
      text: alert.icon
      color: alert.tone
    }
    PlainText {
      id: alertText
      anchors.left: alertIcon.right
      anchors.leftMargin: 10
      anchors.right: alertButton.left
      anchors.rightMargin: 10
      anchors.verticalCenter: parent.verticalCenter
      text: alert.text
      wrapMode: Text.Wrap
      font.pixelSize: t.caption + 1
    }
    ActionButton {
      id: alertButton
      anchors.right: parent.right
      anchors.verticalCenter: parent.verticalCenter
      small: true
      text: alert.action
      onClicked: alert.activated()
    }
  }
}
