import QtQuick
import QtQuick.Layouts

// A 9 px dim note that wraps.
PlainText {
  FuTheme { id: t }
  Layout.fillWidth: true
  color: t.dim
  font.pixelSize: t.sizeNote
  wrapMode: Text.WordWrap
}
