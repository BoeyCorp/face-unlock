import QtQuick
import qs.Commons
import qs.Commons as Commons
import "palette"

// Colors and sizes copied from the Agent Hub plugin (boeycorp.agent-hub), so
// both panels look the same: cards tinted from the popup text color, fixed
// pixel sizes (title 13, section 11, rows 10, notes 9, labels 8).
// Semantic and area colors come from the active Omarchy theme palette.
QtObject {
  readonly property color fg: Commons.Color.popups.text
  readonly property color bg: Commons.Color.popups.background
  readonly property color accent: Commons.Color.accent
  readonly property color urgent: Commons.Color.urgent
  readonly property color warning: Commons.Color.warning
  readonly property color green: FuPalette.green
  readonly property color cyan: FuPalette.cyan
  readonly property color magenta: FuPalette.magenta
  readonly property color orange: FuPalette.orange

  // One theme-derived color per panel area.
  readonly property color areaOverview: accent
  readonly property color areaUnlock: green
  readonly property color areaAttention: cyan
  readonly property color areaSecurity: orange
  readonly property color areaSystem: magenta

  readonly property bool light: (bg.r * 0.299 + bg.g * 0.587 + bg.b * 0.114) > 0.5
  readonly property color dim: light
    ? Qt.rgba(fg.r * 0.58 + bg.r * 0.42, fg.g * 0.58 + bg.g * 0.42, fg.b * 0.58 + bg.b * 0.42, 1)
    : Qt.darker(fg, 1.45)
  readonly property color card: Qt.rgba(fg.r, fg.g, fg.b, light ? 0.04 : 0.055)
  readonly property color cardHover: Qt.rgba(fg.r, fg.g, fg.b, light ? 0.08 : 0.085)
  readonly property color outline: Qt.rgba(fg.r, fg.g, fg.b, light ? 0.14 : 0.18)
  readonly property color track: Qt.rgba(fg.r, fg.g, fg.b, light ? 0.12 : 0.24)
  readonly property color trackSoft: Qt.rgba(fg.r, fg.g, fg.b, light ? 0.08 : 0.12)
  readonly property color cardBorder: Qt.rgba(fg.r, fg.g, fg.b, light ? 0.12 : 0.05)
  readonly property color selectedText: "#FFFFFF"
  readonly property string font: Style.font.family

  // Agent Hub pixel sizes.
  readonly property int sizeTitle: 13
  readonly property int sizeStat: 13
  readonly property int sizeSection: 11
  readonly property int sizeIcon: 11
  readonly property int sizeRow: 10
  readonly property int sizeNote: 9
  readonly property int sizeLabel: 8

  function alpha(c, a) { return Qt.rgba(c.r, c.g, c.b, a) }
  function areaColor(id) {
    if (id === "overview") return areaOverview
    if (id === "unlock") return areaUnlock
    if (id === "attention") return areaAttention
    if (id === "security") return areaSecurity
    if (id === "system") return areaSystem
    return accent
  }
}
