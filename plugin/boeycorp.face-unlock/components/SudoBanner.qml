import QtQuick
import qs.Commons

// The card of the sudo banner (SudoPrompt.qml): face ring, command, where it
// comes from, the scan state, and Allow / Deny. Every label is PlainText: the
// command and window class come from other processes.
Rectangle {
  id: banner

  property var catalog: null
  property bool preview: false
  property string phase: ""
  property string noticeReason: ""
  property string command: ""
  property int pid: 0
  property string windowClass: ""
  property string workspace: ""
  property int secondsLeft: 0
  property int timeout: 30

  signal allowClicked()
  signal denyClicked()

  readonly property bool isNotice: phase === "notice"
  readonly property bool hasButtons: phase === "scanning" || phase === "matched"
  readonly property color tone: phase === "matched" ? t.green
    : (phase === "rejected" || phase === "timeout") ? t.urgent
    : (phase === "notice" || phase === "closed") ? t.warning
    : t.accent

  function tr(key) { return catalog ? catalog.t(key) : key }

  FuTheme { id: t }

  implicitHeight: body.implicitHeight + 32 + (timerBar.visible ? timerBar.height : 0)
  height: implicitHeight
  color: t.bg
  radius: Style.cornerRadius
  border.width: 2
  border.color: t.accent

  // Clicks on the card never reach the "click outside declines" area.
  MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }

  Row {
    id: body
    x: 18; y: 16
    width: parent.width - 36
    spacing: 18

    // ---- face ring
    Item {
      id: ring
      width: 72; height: 72
      anchors.verticalCenter: parent.verticalCenter

      Rectangle {
        anchors.fill: parent
        radius: width / 2
        color: t.card
        border.width: 3
        border.color: banner.phase === "scanning" ? t.alpha(t.accent, 0.25) : banner.tone
      }
      // A quarter arc sweeps while the camera runs.
      Canvas {
        id: sweep
        anchors.fill: parent
        visible: banner.phase === "scanning"
        onPaint: {
          var ctx = getContext("2d")
          ctx.reset()
          ctx.lineWidth = 3
          ctx.strokeStyle = t.accent
          ctx.beginPath()
          ctx.arc(width / 2, height / 2, width / 2 - 1.5, -Math.PI / 2, 0)
          ctx.stroke()
        }
        RotationAnimator on rotation {
          from: 0; to: 360
          duration: 1100
          loops: Animation.Infinite
          running: sweep.visible
        }
      }
      PlainText {
        anchors.centerIn: parent
        text: "\u{F0C7B}"
        color: banner.tone
        font.pixelSize: 30
      }
      Rectangle {
        visible: banner.phase !== "scanning"
        width: 24; height: 24; radius: 12
        x: parent.width - 20; y: parent.height - 20
        color: t.bg
        border.width: 2
        border.color: banner.tone
        PlainText {
          anchors.centerIn: parent
          color: banner.tone
          font.pixelSize: 13
          text: banner.phase === "matched" ? "\u{F012C}"
            : (banner.phase === "rejected" || banner.phase === "timeout") ? "\u{F0156}"
            : "\u{F0306}"
        }
      }
    }

    // ---- text
    Column {
      id: info
      width: body.width - ring.width - (buttons.visible ? buttons.width + body.spacing : 0) - body.spacing
      anchors.verticalCenter: parent.verticalCenter
      spacing: 6

      Row {
        spacing: 10
        width: parent.width
        Rectangle {
          id: chip
          width: chipText.implicitWidth + 12; height: chipText.implicitHeight + 4
          color: t.urgent
          radius: 2
          anchors.verticalCenter: parent.verticalCenter
          PlainText {
            id: chipText
            anchors.centerIn: parent
            text: banner.tr("sudo.tag")
            color: t.bg
            bold: true
            font.pixelSize: 10
          }
        }
        Rectangle {
          id: previewChip
          visible: banner.preview
          width: previewChipText.implicitWidth + 12; height: previewChipText.implicitHeight + 4
          color: t.alpha(t.accent, 0.18)
          border.width: 1
          border.color: t.alpha(t.accent, 0.55)
          radius: 2
          anchors.verticalCenter: parent.verticalCenter
          PlainText {
            id: previewChipText
            anchors.centerIn: parent
            text: banner.tr("sudo.previewTag")
            color: t.accent
            bold: true
            font.pixelSize: 10
          }
        }
        PlainText {
          visible: !banner.isNotice
          width: parent.width - chip.width - (previewChip.visible ? previewChip.width + 10 : 0) - 10
          text: "# " + banner.command
          elide: Text.ElideRight
          font.pixelSize: 15
          anchors.verticalCenter: parent.verticalCenter
        }
      }
      PlainText {
        visible: !banner.isNotice
        width: parent.width
        elide: Text.ElideRight
        color: t.dim
        font.pixelSize: 11
        text: banner.preview
          ? (banner.windowClass !== "" ? banner.tr("sudo.previewFrom").arg(banner.windowClass) : banner.tr("sudo.previewMeta"))
          : (banner.windowClass !== ""
            ? banner.tr("sudo.from").arg(banner.windowClass).arg(banner.workspace).arg(banner.pid)
            : banner.tr("sudo.fromPid").arg(banner.pid))
      }
      PlainText {
        width: parent.width
        wrapMode: Text.WordWrap
        color: banner.tone
        font.pixelSize: 13
        text: banner.isNotice
          ? banner.tr("sudo." + banner.noticeReason)
          : (banner.preview && banner.phase === "matched"
            ? banner.tr("sudo.previewMatched")
            : banner.tr("sudo." + (banner.phase || "scanning")))
      }
    }

    // ---- buttons
    Column {
      id: buttons
      visible: banner.hasButtons
      width: 210
      spacing: 8
      anchors.verticalCenter: parent.verticalCenter

      SudoButton {
        width: parent.width
        label: banner.tr("sudo.allow")
        keyHint: "Enter"
        glyph: banner.phase === "matched" ? "\u{F012C}" : ""
        tone: t.green
        filled: banner.phase === "matched"
        enabled: banner.phase === "matched"
        onClicked: banner.allowClicked()
      }
      SudoButton {
        width: parent.width
        label: banner.tr("sudo.deny")
        keyHint: "Esc"
        tone: t.urgent
        onClicked: banner.denyClicked()
      }
    }
  }

  // ---- the Allow time left
  Rectangle {
    id: timerBar
    visible: banner.phase === "matched"
    anchors.bottom: parent.bottom
    anchors.left: parent.left
    anchors.right: parent.right
    anchors.margins: 2
    height: 3
    color: t.trackSoft
    Rectangle {
      height: parent.height
      width: parent.width * (banner.timeout > 0 ? banner.secondsLeft / banner.timeout : 0)
      color: t.dim
      Behavior on width { NumberAnimation { duration: Style.duration(1000) } }
    }
  }
}
