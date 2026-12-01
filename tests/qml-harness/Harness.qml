import QtQuick
import qs.Commons
import "components"

// Test harness: the real QuickCard and SettingsView with mock data.
// tests/render-ui.sh runs it in a standalone Quickshell window.
Item {
  id: root
  property string view: "quick"     // quick, alert, overview, unlock, attention, security, system
  readonly property bool card: view === "quick" || view === "alert"

  FuTheme { id: t }

  FaceUnlockService {
    id: svc
    autoRefresh: false
    full: !root.card
    status: root.view === "alert" ? Mock.alert : Mock.normal
    selftest: Mock.selftest
    lockoutLeft: root.view === "alert" ? 238 : 0
  }

  Rectangle { x: 10; y: 10; width: root.card ? 420 : 564; height: root.card ? quick.implicitHeight + 28 : 1180 - 20; color: t.bg; radius: 14; border.width: 2; border.color: t.accent }

  QuickCard {
    id: quick
    visible: root.card
    x: 24; y: 24
    width: 392
    fu: svc
    statusText: root.view === "alert" ? "Lockout · 3:58 left" : "Ready · 5 poses enrolled"
  }

  SettingsView {
    visible: !root.card
    x: 12; y: 12
    width: 560
    height: 1156
    service: svc
    currentTab: root.card ? "overview" : root.view
  }
}
