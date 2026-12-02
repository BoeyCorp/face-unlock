import QtQuick
import Quickshell
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "components"

// Face unlock in the bar. A click opens one panel with every page (Overview,
// Unlock, Attention, Security, System), in the Agent Hub layout. Keys in the
// panel: 1-5 pick a tab, r refreshes, j/k or the arrows scroll, Esc closes.
BarWidget {
  id: root
  moduleName: "boeycorp.face-unlock"
  implicitWidth: root.vertical ? root.barSize : button.implicitWidth
  implicitHeight: root.vertical ? button.implicitHeight : root.barSize

  property bool popupOpen: false

  function close() { popupOpen = false }
  function openTab(tab) {
    facePanel.selectTab(tab || "overview")
    popupOpen = true
  }

  Translations { id: strings; directory: Qt.resolvedUrl("i18n") }

  FaceUnlockService {
    id: faceService
    // The panel shows camera, PAM and model data: read them while it is open.
    full: root.popupOpen
  }

  onPopupOpenChanged: if (popupOpen) { faceService.errorText = ""; faceService.refresh(); faceService.runSelftest() }

  function statusLine() {
    if (faceService.lockdown) return strings.t("status.lockdown")
    switch (faceService.state) {
    case "missing": return strings.t("status.missing")
    case "setup": return strings.t("status.setup")
    case "enroll": return strings.t("status.enroll")
    case "paused": return strings.t("status.paused")
    case "lockout": return strings.t("status.lockout").arg(faceService.clock(faceService.lockoutLeft))
    default: return strings.t("status.ready")
    }
  }

  function headerSubtitle() {
    if (faceService.lockdown || faceService.state !== "ready") return statusLine()
    if (faceService.attentionRunning) return strings.t("status.readyAttention")
    var parts = [strings.t("status.ready")]
    var poses = (faceService.system.profiles || []).length
    if (poses > 0) parts.push(strings.tn("status.poses", poses).arg(poses))
    if (faceService.selftestTotal > 0) parts.push(strings.t("status.health").arg(faceService.selftestPasses).arg(faceService.selftestTotal))
    return parts.join(" · ")
  }

  ShellIpc {
    target: "boeycorp.face-unlock"
    function open(): string { root.openTab("overview"); return "ok" }
    function close(): string { root.close(); return "ok" }
    function toggle(): string { if (root.popupOpen) root.close(); else root.openTab("overview"); return "ok" }
    // `face-unlock settings` and older callers: open the panel on a tab.
    function settings(): string { root.openTab("unlock"); return "ok" }
    function settingsTab(tab: string): string {
      if (["overview", "unlock", "attention", "security", "system"].indexOf(tab) < 0) return "invalid tab"
      root.openTab(tab)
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
      if (root.popupOpen) root.close()
      else root.openTab(mouseButton === Qt.RightButton ? "unlock" : "overview")
    }
  }

  KeyboardPanel {
    id: panel
    anchorItem: button
    owner: root
    bar: root.bar
    open: root.popupOpen
    focusTarget: keyCatcher
    contentWidth: panel.fittedContentWidth(Style.space(450))
    contentHeight: panel.fittedContentHeight(facePanel.neededHeight, Style.space(1050))

    PanelKeyCatcher {
      id: keyCatcher
      anchors.fill: parent
      onMoveRequested: function(dx, dy) { if (dy !== 0) facePanel.scrollBy(dy * 56) }
      onCloseRequested: root.close()
      onTextKey: function(text) {
        var n = parseInt(text)
        if (n >= 1 && n <= 5) facePanel.selectTab(facePanel.tabIds[n - 1])
        else if (text === "r" || text === "R") { faceService.refresh(); faceService.runSelftest() }
        else if (text === "q" || text === "Q") root.close()
      }

      FacePanel {
        id: facePanel
        anchors.fill: parent
        fu: faceService
        statusText: root.headerSubtitle()
        onCloseRequested: root.close()
      }
    }
  }
}
