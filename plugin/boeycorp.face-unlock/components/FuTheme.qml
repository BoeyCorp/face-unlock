import QtQuick
import qs.Commons
import qs.Commons as Commons

// Colors and sizes for face-unlock, in the Agent Hub style: rounded cards
// tinted from the popup text color, so every theme (light or dark) works.
QtObject {
  readonly property color fg: Commons.Color.popups.text
  readonly property color bg: Commons.Color.popups.background
  readonly property color accent: Commons.Color.accent
  readonly property color urgent: Commons.Color.urgent
  readonly property color warning: Commons.Color.warning
  readonly property bool light: (bg.r * 0.299 + bg.g * 0.587 + bg.b * 0.114) > 0.5
  readonly property color dim: light
    ? Qt.rgba(fg.r * 0.58 + bg.r * 0.42, fg.g * 0.58 + bg.g * 0.42, fg.b * 0.58 + bg.b * 0.42, 1)
    : Qt.darker(fg, 1.45)
  readonly property color card: Qt.rgba(fg.r, fg.g, fg.b, light ? 0.04 : 0.055)
  readonly property color card2: Qt.rgba(fg.r, fg.g, fg.b, light ? 0.07 : 0.09)
  readonly property color control: Qt.rgba(fg.r, fg.g, fg.b, light ? 0.12 : 0.16)
  readonly property color controlHot: Qt.rgba(fg.r, fg.g, fg.b, light ? 0.18 : 0.24)
  readonly property color accentText: "#ffffff"
  readonly property string font: Style.font.family
  readonly property int body: Style.font.body
  readonly property int caption: Style.font.caption
  readonly property int subtitle: Style.font.subtitle
  readonly property int heading: Style.font.heading
  readonly property int radius: 12
  readonly property int smallRadius: 7
}
