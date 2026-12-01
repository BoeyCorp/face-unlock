pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons as Commons

// Reads semantic palette colors (green, cyan, magenta, orange) from the active
// Omarchy theme's colors.toml so the plugin follows theme switches live.
QtObject {
  id: pal

  property color green: "#9ece6a"
  property color cyan: "#0db9d7"
  property color magenta: "#ad8ee6"
  property color orange: "#eb927b"

  function loadColors(raw) {
    var lines = String(raw || "").split("\n")
    var named = Object.create(null)
    for (var i = 0; i < lines.length; i++) {
      var m = lines[i].match(/^\s*([A-Za-z0-9_-]+)\s*=\s*(?:"(#[0-9A-Fa-f]{6})"|'(#[0-9A-Fa-f]{6})'|(#[0-9A-Fa-f]{6}))(?:\s*(?:#.*)?$)/)
      if (!m) continue
      named[m[1]] = m[2] || m[3] || m[4]
    }
    green = named.green || named.color2 || "#9ece6a"
    cyan = named.bright_cyan || named.cyan || named.color14 || named.color6 || "#0db9d7"
    magenta = named.magenta || named.color5 || "#ad8ee6"
    orange = named.orange || named.bright_yellow || named.yellow || named.color3 || "#eb927b"
  }

  property FileView colorsFile: FileView {
    path: Commons.Color.currentThemePath + "/colors.toml"
    blockLoading: true
    watchChanges: false
    printErrors: false
    onLoaded: pal.loadColors(text())
  }

  property Connections themeWatch: Connections {
    target: Commons.Color
    function onAccentChanged() { colorsFile.reload() }
    function onBackgroundChanged() { colorsFile.reload() }
    function onForegroundChanged() { colorsFile.reload() }
  }
}
