import QtQuick
import Quickshell
import "plugin"

// Standalone Quickshell config for tests/render-ui.sh. FU_VIEW picks the view.
ShellRoot {
  FloatingWindow {
    title: "face-unlock-harness"
    implicitWidth: 600
    implicitHeight: 1200
    color: "#0e0e14"
    Harness {
      anchors.fill: parent
      view: Quickshell.env("FU_VIEW") || "quick"
    }
  }
}
