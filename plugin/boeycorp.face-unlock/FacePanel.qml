import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.Commons
import qs.Commons as Commons
import "components"
import "tabs"

// Everything that opens from the bar icon, in the Agent Hub layout: a header
// card, a tab bar, and one scrolling column of section cards per tab.
// BarWidget.qml puts it in a KeyboardPanel; the test harness renders it alone.
ColumnLayout {
  id: panel
  property var fu: null
  property string currentTab: "overview"
  property string statusText: ""
  signal closeRequested()
  readonly property var tabIds: ["overview", "unlock", "attention", "security", "system"]
  readonly property real neededHeight: header.implicitHeight + tabs.implicitHeight + body.implicitHeight + spacing * 2 + 24

  spacing: 8
  FuTheme { id: t }
  Commons.Translations { id: strings; directory: Qt.resolvedUrl("i18n") }

  function scrollBy(dy) {
    flick.contentY = Math.max(0, Math.min(flick.contentHeight - flick.height, flick.contentY + dy))
  }
  function selectTab(id) {
    if (tabIds.indexOf(id) < 0) return
    currentTab = id
    flick.contentY = 0
  }

  Header {
    id: header
    title: strings.t("title")
    subtitle: panel.statusText
    subtitleColor: panel.fu && panel.fu.lockdown ? t.urgent
      : (panel.fu && panel.fu.state === "lockout" ? t.warning : t.dim)
    IconButton { icon: "\u{F0450}"; onClicked: { panel.fu.refresh(); panel.fu.runSelftest() } }
    IconButton { icon: "\u{F0156}"; onClicked: panel.closeRequested() }
  }

  TabBar {
    id: tabs
    current: panel.currentTab
    tabs: panel.tabIds.map(function(id) { return { id: id, label: strings.t("tab." + id), color: t.areaColor(id) } })
    onPicked: function(id) { panel.selectTab(id) }
  }

  Flickable {
    id: flick
    Layout.fillWidth: true
    Layout.fillHeight: true
    contentWidth: width
    contentHeight: body.implicitHeight
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    flickableDirection: Flickable.VerticalFlick
    ScrollBar.vertical: ScrollBar {
      policy: flick.contentHeight > (flick.height + 2) ? ScrollBar.AsNeeded : ScrollBar.AlwaysOff
    }

    ColumnLayout {
      id: body
      width: flick.width
      spacing: 8
      // Only the open tab is built, so a closed tab costs nothing.
      Loader {
        Layout.fillWidth: true
        active: panel.fu !== null
        sourceComponent: ({
          overview: overviewTab, unlock: unlockTab, attention: attentionTab,
          security: securityTab, system: systemTab
        })[panel.currentTab]
      }
    }
  }

  Component { id: overviewTab; OverviewTab { fu: panel.fu; onCloseRequested: panel.closeRequested() } }
  Component { id: unlockTab; UnlockTab { fu: panel.fu; onCloseRequested: panel.closeRequested() } }
  Component { id: attentionTab; AttentionTab { fu: panel.fu; onCloseRequested: panel.closeRequested() } }
  Component { id: securityTab; SecurityTab { fu: panel.fu; onCloseRequested: panel.closeRequested() } }
  Component { id: systemTab; SystemTab { fu: panel.fu; onCloseRequested: panel.closeRequested() } }
}
