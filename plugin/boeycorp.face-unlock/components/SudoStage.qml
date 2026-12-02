import QtQuick
import qs.Commons

// What the sudo banner draws over the screen (SudoPrompt.qml): the dim with a
// hole for the window that asks, its glow, the line, and the banner. Kept apart
// from the layer-shell window so tests/render-ui.sh can draw it in a window.
Item {
  id: stage
  focus: true

  // SudoPrompt.qml, or a mock with the same properties and functions.
  property var prompt: ({ phase: "", shown: false, interactive: false, target: null, request: null,
    noticeReason: "", secondsLeft: 0 })
  property var catalog: null
  // lastIpcObject of the Hyprland monitor the overlay is on.
  property var monitorIpc: ({})

  FuTheme { id: t }

  readonly property var mipc: stage.monitorIpc
  // The bar keeps its place: dim and drop below the reserved top edge.
  readonly property int topEdge: stage.mipc.reserved ? Math.max(0, Number(stage.mipc.reserved[1]) || 0) : 0
  readonly property var win: prompt.target && prompt.target.onScreen && prompt.interactive ? prompt.target : null
  readonly property real dimAlpha: prompt.interactive ? 0.55 : 0

  Keys.onPressed: function(event) {
    if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) { prompt.answer(true); event.accepted = true }
    else if (event.key === Qt.Key_Escape) { prompt.answer(false); event.accepted = true }
  }
  Connections {
    target: stage.prompt
    ignoreUnknownSignals: true
    function onInteractiveChanged() { if (prompt.interactive) stage.forceActiveFocus() }
  }

  // A click outside the banner declines.
  MouseArea {
    anchors.fill: parent
    enabled: prompt.interactive
    onClicked: prompt.answer(false)
  }

  // Dim everything below the bar except the window that asks.
  Item {
    id: dim
    x: 0; y: stage.topEdge
    width: stage.width; height: stage.height - stage.topEdge
    opacity: stage.dimAlpha > 0 ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: Style.duration(160); easing.type: Easing.OutCubic } }
    readonly property color shade: Qt.rgba(0, 0, 0, 0.55)
    readonly property real hx: stage.win ? Math.max(0, stage.win.x) : 0
    readonly property real hy: stage.win ? Math.max(0, stage.win.y - stage.topEdge) : 0
    readonly property real hw: stage.win ? Math.min(width - hx, stage.win.w) : 0
    readonly property real hh: stage.win ? Math.min(height - hy, stage.win.h) : 0

    Rectangle { visible: !stage.win; anchors.fill: parent; color: dim.shade }
    Rectangle { visible: !!stage.win; x: 0; y: 0; width: dim.width; height: dim.hy; color: dim.shade }
    Rectangle { visible: !!stage.win; x: 0; y: dim.hy + dim.hh; width: dim.width; height: dim.height - dim.hy - dim.hh; color: dim.shade }
    Rectangle { visible: !!stage.win; x: 0; y: dim.hy; width: dim.hx; height: dim.hh; color: dim.shade }
    Rectangle { visible: !!stage.win; x: dim.hx + dim.hw; y: dim.hy; width: dim.width - dim.hx - dim.hw; height: dim.hh; color: dim.shade }

    // The glow around the window that asks.
    Rectangle {
      visible: !!stage.win
      x: dim.hx - 6; y: dim.hy - 6
      width: dim.hw + 12; height: dim.hh + 12
      color: "transparent"
      radius: Style.cornerRadius + 4
      border.width: 4
      border.color: t.alpha(t.accent, 0.25)
    }
    Rectangle {
      visible: !!stage.win
      x: dim.hx - 2; y: dim.hy - 2
      width: dim.hw + 4; height: dim.hh + 4
      color: "transparent"
      radius: Style.cornerRadius
      border.width: 2
      border.color: t.accent
    }
  }

  // The line from the banner to the window: down, across, down.
  Item {
    id: link
    anchors.fill: parent
    visible: !!stage.win && stage.win.y - 6 > banner.y + banner.height + 16
    readonly property real fromY: banner.y + banner.height
    readonly property real toY: stage.win ? stage.win.y - 6 : 0
    readonly property real toX: stage.win ? Math.max(0, stage.win.x) + Math.min(stage.win.w, 160) / 2 + 20 : 0
    readonly property real fromX: Math.max(banner.x + 40, Math.min(banner.x + banner.width - 40, toX))
    readonly property real midY: fromY + (toY - fromY) / 2

    Rectangle { color: t.accent; x: link.fromX - 1.5; y: link.fromY; width: 3; height: link.midY - link.fromY }
    Rectangle {
      color: t.accent
      x: Math.min(link.fromX, link.toX) - 1.5; y: link.midY - 1.5
      width: Math.abs(link.toX - link.fromX) + 3; height: 3
    }
    Rectangle { color: t.accent; x: link.toX - 1.5; y: link.midY; width: 3; height: link.toY - link.midY }
    Rectangle { color: t.accent; width: 13; height: 13; radius: 6.5; x: link.toX - 6.5; y: link.toY - 6.5 }
  }

  SudoBanner {
    id: banner
    width: Math.min(760, stage.width - 32)
    x: Math.round((stage.width - width) / 2)
    y: prompt.shown ? stage.topEdge : stage.topEdge - height
    Behavior on y { NumberAnimation { duration: Style.duration(180); easing.type: Easing.Bezier; easing.bezierCurve: Style.easeOut } }

    catalog: strings
    preview: prompt.previewMode === true
    phase: prompt.phase
    noticeReason: prompt.noticeReason
    command: prompt.request ? prompt.request.command : ""
    pid: prompt.request ? prompt.request.pid : 0
    windowClass: prompt.target ? prompt.target.cls : ""
    workspace: prompt.target ? prompt.target.ws : ""
    secondsLeft: prompt.secondsLeft
    timeout: prompt.request ? prompt.request.timeout : 30

    onAllowClicked: prompt.answer(true)
    onDenyClicked: prompt.answer(false)
  }
}
