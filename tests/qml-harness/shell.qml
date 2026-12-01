import QtQuick
import Quickshell
import "plugin"

// Standalone Quickshell config for tests/render-ui.sh. FU_VIEW picks the view.
ShellRoot {
  FloatingWindow {
    title: "face-unlock-harness"
    implicitWidth: Quickshell.env("FU_VIEW") === "sudo-stage" ? 1280 : (Quickshell.env("FU_VIEW") === "sudo" ? 800 : 520)
    implicitHeight: Quickshell.env("FU_VIEW") === "sudo-stage" ? 800 : (Quickshell.env("FU_VIEW") === "sudo" ? 1000 : 1300)
    color: "#0e0e14"
    Loader {
      anchors.fill: parent
      sourceComponent: Quickshell.env("FU_VIEW") === "sudo" ? sudoView : (Quickshell.env("FU_VIEW") === "sudo-stage" ? stageView : panelView)
    }
    Component { id: panelView; Harness { view: Quickshell.env("FU_VIEW") || "overview" } }
    Component { id: sudoView; SudoHarness { } }
    Component { id: stageView; SudoStageHarness { } }
  }
}
