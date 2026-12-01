import QtQuick
import QtQuick.Layouts
import qs.Commons as Commons

// Item 6: strictness spectrum bar from 0.50 (Lenient, green) to 0.95 (Strict, red)
// with a positioned marker at the active threshold.
ColumnLayout {
  id: slider
  property string sensitivity: ""
  property real minVal: 0.50
  property real maxVal: 0.95

  readonly property real numericVal: Number(sensitivity)
  readonly property bool valid: sensitivity !== "" && !isNaN(numericVal) && isFinite(numericVal)
  readonly property real ratio: valid ? Math.max(0, Math.min(1, (numericVal - minVal) / (maxVal - minVal))) : 0.4316
  readonly property real lenientRatio: (0.64 - minVal) / (maxVal - minVal)
  readonly property real strictRatio: (0.75 - minVal) / (maxVal - minVal)

  FuTheme { id: t }
  Commons.Translations { id: strings; directory: Qt.resolvedUrl("../i18n") }
  Layout.fillWidth: true
  spacing: 2

  // Marker readout positioned above the track.
  Item {
    Layout.fillWidth: true
    Layout.preferredHeight: 14
    PlainText {
      id: markerTag
      visible: slider.valid
      text: slider.sensitivity
      bold: true
      font.pixelSize: t.sizeLabel
      x: Math.max(0, Math.min(parent.width - width, Math.round(parent.width * slider.ratio - width / 2)))
      anchors.bottom: parent.bottom
    }
  }

  // Gradient track + marker pill.
  Item {
    Layout.fillWidth: true
    Layout.preferredHeight: 16

    Rectangle {
      anchors.left: parent.left
      anchors.right: parent.right
      anchors.verticalCenter: parent.verticalCenter
      height: 8
      radius: 4
      gradient: Gradient {
        orientation: Gradient.Horizontal
        GradientStop { position: 0.0; color: t.green }
        GradientStop { position: 0.55; color: t.warning }
        GradientStop { position: 1.0; color: t.urgent }
      }
    }

    // Marker outline (matches panel bg for crisp contrast against gradient).
    Rectangle {
      visible: slider.valid
      width: 8
      height: 16
      radius: 3
      color: t.bg
      anchors.verticalCenter: parent.verticalCenter
      x: Math.max(0, Math.min(parent.width - width, Math.round(parent.width * slider.ratio - width / 2)))

      Rectangle {
        anchors.centerIn: parent
        width: 4
        height: 14
        radius: 2
        color: t.selectedText
      }
    }
  }

  // Scale ticks below the track.
  Item {
    Layout.fillWidth: true
    Layout.preferredHeight: 12

    PlainText {
      anchors.left: parent.left
      text: "0.50"
      color: t.dim
      font.pixelSize: t.sizeLabel
    }
    PlainText {
      x: Math.round(parent.width * slider.lenientRatio - width / 2)
      text: strings.t("strict.lenientShort")
      color: t.dim
      font.pixelSize: t.sizeLabel
    }
    PlainText {
      x: Math.round(parent.width * slider.strictRatio - width / 2)
      text: strings.t("strict.strictShort")
      color: t.dim
      font.pixelSize: t.sizeLabel
    }
    PlainText {
      anchors.right: parent.right
      text: "0.95"
      color: t.dim
      font.pixelSize: t.sizeLabel
    }
  }
}
