import QtQuick
import QtQuick.Layouts
import qs.Ui

// The Omarchy Button at Agent Hub size (10 px). `sudo` adds a tag: the action
// opens a terminal for the password. `red` colors the icon for emergencies.
Button {
  property bool sudo: false
  property bool red: false
  FuTheme { id: t }
  fontFamily: t.font
  fontSize: t.sizeRow
  iconSize: t.sizeRow + 1
  accent: red ? t.urgent : t.accent
  text: _label + (sudo ? "  ·  sudo" : "")
  property string label: ""
  readonly property string _label: label
}
