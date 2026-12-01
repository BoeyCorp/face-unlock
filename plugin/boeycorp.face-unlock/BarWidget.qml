import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "components"

// Face unlock in the bar. A click opens a small card with the most used
// parts. "All settings…" opens the full settings window (SettingsWindow.qml).
BarWidget {
  id: root
  moduleName: "boeycorp.face-unlock"
  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  property bool popupOpen: false
  property bool settingsOpen: false
  property string settingsTab: "overview"

  function close() { popupOpen = false }

  function openSettings(tab) {
    if (tab) settingsTab = tab
    popupOpen = false
    settingsOpen = true
    // Already open: switch the tab there too.
    if (settingsLoader.item) settingsLoader.item.currentTab = settingsTab
  }

  Translations { id: strings; directory: Qt.resolvedUrl("i18n") }
  FuTheme { id: t }

  FaceUnlockService {
    id: faceService
    full: root.settingsOpen
  }

  onPopupOpenChanged: if (popupOpen) faceService.refresh()

  function statusLine() {
    switch (faceService.state) {
    case "missing": return strings.t("status.missing")
    case "setup": return strings.t("status.setup")
    case "enroll": return strings.t("status.enroll")
    case "paused": return strings.t("status.paused")
    case "lockout": return strings.t("status.lockout").arg(faceService.clock(faceService.lockoutLeft))
    default: return strings.t("status.ready")
    }
  }

  ShellIpc {
    target: "boeycorp.face-unlock"
    function open(): string { root.popupOpen = true; return "ok" }
    function close(): string { root.close(); return "ok" }
    function settings(): string { root.openSettings("overview"); return "ok" }
    function settingsTab(tab: string): string {
      if (["overview", "unlock", "attention", "security", "system"].indexOf(tab) < 0) return "invalid tab"
      root.openSettings(tab)
      return "ok"
    }
  }

  WidgetButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: faceService.state === "paused" ? "\u{F05F9}" : (faceService.attentionRunning ? "\u{F0420}" : "\u{F0C7B}")
    active: faceService.state === "lockout" || faceService.newSnapshots > 0
    tooltipText: strings.t("tooltip").arg(root.statusLine())
    onPressed: function(mouseButton) {
      if (mouseButton === Qt.RightButton) root.openSettings("overview")
      else root.popupOpen = !root.popupOpen
    }
  }

  PopupCard {
    id: popup
    anchorItem: root
    bar: root.bar
    owner: root
    open: root.popupOpen
    contentWidth: popup.fittedContentWidth(Style.space(400))
    contentHeight: popup.fittedContentHeight(column.implicitHeight)

    QuickCard {
      id: column
      width: parent.width
      fu: faceService
      statusText: root.statusLine()
      onCloseRequested: root.close()
      onSettingsRequested: function(tab) { root.openSettings(tab) }
    }
  }

  // The window gets its service at creation, so no binding ever sees null.
  Loader {
    id: settingsLoader
    active: root.settingsOpen
    sourceComponent: Component {
      SettingsWindow {
        service: faceService
        currentTab: root.settingsTab
        visible: true
        // Close after this signal returns, not inside the window's own handler.
        onWindowClosed: Qt.callLater(function() { root.settingsOpen = false })
      }
    }
  }


}
