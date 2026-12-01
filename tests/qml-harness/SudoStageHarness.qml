import QtQuick
import qs.Commons
import "components"

// Test harness: the whole sudo overlay (dim, glow, line, banner) over a fake
// desktop with three windows. The terminal at the bottom left ran sudo.
Item {
  id: root
  Translations { id: strings; directory: Qt.resolvedUrl("i18n") }
  FuTheme { id: t }

  Rectangle {
    anchors.fill: parent
    gradient: Gradient {
      GradientStop { position: 0; color: "#3b2a55" }
      GradientStop { position: 1; color: "#1a1b26" }
    }
  }
  Rectangle { x: 0; y: 0; width: parent.width; height: 30; color: "#13141c" }
  Repeater {
    model: [
      { x: 40, y: 50, w: 600, h: 300, name: "firefox" },
      { x: 660, y: 50, w: 580, h: 710, name: "nvim" },
      { x: 40, y: 370, w: 600, h: 390, name: "ghostty: sudo pacman -Syu" }
    ]
    Rectangle {
      x: modelData.x; y: modelData.y; width: modelData.w; height: modelData.h
      color: "#1f2030"; radius: 6
      border.width: 2; border.color: "#414868"
      PlainText { x: 12; y: 10; text: modelData.name; color: t.dim; font.pixelSize: 12 }
    }
  }

  QtObject {
    id: mock
    property string phase: "matched"
    property bool shown: true
    property bool interactive: true
    property string noticeReason: ""
    property int secondsLeft: 21
    property var request: ({ id: "1", pid: 4182, timeout: 30, tree: [4182], command: "pacman -Syu" })
    property var target: ({ x: 40, y: 370, w: 600, h: 390, cls: "ghostty", ws: "2", onScreen: true })
    function answer(allow) { }
  }

  SudoStage {
    anchors.fill: parent
    prompt: mock
    catalog: strings
    monitorIpc: ({ reserved: [0, 30, 0, 0] })
  }
}
