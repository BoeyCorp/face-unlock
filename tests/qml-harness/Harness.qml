import QtQuick
import qs.Commons
import "components"

// Test harness: the real FacePanel with mock data, in a frame like the
// KeyboardPanel popup. tests/render-ui.sh runs it in a standalone window.
Item {
  id: root
  property string view: "overview"     // overview, alert, unlock, attention, security, system
  readonly property string tab: view === "alert" ? "overview" : view

  FuTheme { id: t }

  FaceUnlockService {
    id: svc
    autoRefresh: false
    full: true
    status: root.view === "alert" ? Mock.alert : Mock.normal
    selftest: Mock.selftest
    lockoutLeft: root.view === "alert" ? 238 : 0
  }

  Rectangle {
    x: 10; y: 10
    width: 450 + 2 * 14 + 4
    height: Math.min(parent.height - 20, panel.neededHeight + 2 * 14 + 4)
    color: t.bg
    radius: 14
    border.width: 2
    border.color: t.accent

    FacePanel {
      id: panel
      anchors.fill: parent
      anchors.margins: 16
      fu: svc
      currentTab: root.tab
      statusText: root.view === "alert" ? "Lockout · 3:58 left" : "Ready"
    }
  }
}
