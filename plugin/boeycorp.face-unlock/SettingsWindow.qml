import QtQuick
import Quickshell
import "components"

// The floating settings window. Hyprland floats it with a window rule on
// the title (see README).
FloatingWindow {
  id: window
  title: "Face Unlock Settings"
  implicitWidth: 560
  implicitHeight: 900
  minimumSize: Qt.size(480, 560)
  color: t.bg

  property alias service: view.service
  property alias currentTab: view.currentTab
  signal windowClosed()

  FuTheme { id: t }
  onVisibleChanged: if (!visible) windowClosed()

  SettingsView {
    id: view
    anchors.fill: parent
    onCloseRequested: window.visible = false
  }
}
