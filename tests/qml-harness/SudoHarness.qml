import QtQuick
import qs.Commons
import "components"

// Test harness: the real sudo banner in each phase, one under the other.
Item {
  id: root
  Translations { id: strings; directory: Qt.resolvedUrl("i18n") }
  Column {
    x: 20; y: 20
    spacing: 18
    Repeater {
      model: [
        { phase: "scanning" }, { phase: "matched" }, { phase: "rejected" },
        { phase: "timeout" }, { phase: "closed" }, { phase: "notice", reason: "lockdown" },
        { phase: "matched", cls: "", cmd: "pacman -S <b>bold</b> " + "x".repeat(200) }
      ]
      SudoBanner {
        width: 760
        catalog: strings
        phase: modelData.phase
        noticeReason: modelData.reason || ""
        command: modelData.cmd || "pacman -Syu"
        pid: 4182
        windowClass: modelData.cls === undefined ? "com.mitchellh.ghostty" : modelData.cls
        workspace: "2"
        secondsLeft: 21
        timeout: 30
      }
    }
  }
}
