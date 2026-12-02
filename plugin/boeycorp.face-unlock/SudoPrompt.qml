import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "components"

// The sudo banner (design D2 "Linked", mockups/sudo/sudo-D2.png). lib/pam-gate
// calls it over IPC (target boeycorp.face-unlock.sudo):
//
//   request <json>          a sudo request starts; answers "ok" when it shows
//   update <id> <phase>     matched, rejected, timeout or closed
//   notice <reason>         lockdown or lockout: the face is off for sudo
//
// It drops from the bar, dims the screen and lights the window that ran sudo,
// with a line from the banner to that window. Allow comes on only after a face
// match. The answer goes to $XDG_RUNTIME_DIR/face-unlock/sudo/answer, which
// pam-gate reads. This banner only asks: PAM still makes every decision, and
// without it sudo asks for the password.
Item {
  id: root

  // Injected by the shell service loader.
  property var shell: null

  // { id, command, pid, tree, timeout }, or null.
  property var request: null
  // "", "scanning", "matched", "rejected", "timeout", "closed", "notice"
  property string phase: ""
  property string noticeReason: ""
  property int secondsLeft: 0
  property bool previewMode: false
  // The window that ran sudo: { x, y, w, h, cls, ws, onScreen }, or null.
  property var target: null

  readonly property bool shown: phase !== ""
  readonly property bool interactive: phase === "scanning" || phase === "matched"
  readonly property string runtimeDir: Quickshell.env("XDG_RUNTIME_DIR")

  FuTheme { id: t }
  Translations { id: strings; directory: Qt.resolvedUrl("i18n") }

  // ------------------------------------------------------------------ IPC
  ShellIpc {
    target: "boeycorp.face-unlock.sudo"

    function request(payload: string): string {
      if (root.interactive && !root.previewMode) return "busy"
      var o = null
      try { o = JSON.parse(String(payload).slice(0, 8192)) } catch (e) { return "bad" }
      var r = root.validRequest(o)
      if (!r) return "bad"
      root.open(r)
      return "ok"
    }

    // Visual-only preview (face-unlock preview sudo): never writes an answer or signals any process.
    function preview(): string {
      if (root.interactive) return "busy"
      root.openPreview()
      return "ok"
    }

    function update(id: string, phase: string): string {
      if (root.previewMode) return "gone"
      if (!root.request || String(id) !== root.request.id) return "gone"
      if (phase === "matched") {
        if (root.phase !== "scanning") return "gone"
        root.secondsLeft = root.request.timeout
        root.phase = "matched"
        return "ok"
      }
      if (phase === "rejected" || phase === "timeout" || phase === "closed") {
        if (!root.interactive) return "gone"
        root.finish(phase)
        return "ok"
      }
      return "bad"
    }

    function notice(reason: string): string {
      if (root.interactive) return "busy"
      if (reason !== "lockdown" && reason !== "lockout") return "bad"
      root.request = null
      root.target = null
      root.noticeReason = reason
      root.phase = "notice"
      closeTimer.interval = 2600
      closeTimer.restart()
      return "ok"
    }
  }

  // Bound every field: the payload is text from another process.
  function validRequest(o) {
    if (!o || typeof o !== "object") return null
    var id = String(o.id || "")
    if (!/^[0-9]{1,10}$/.test(id)) return null
    var pid = Number(o.pid)
    if (!(pid > 1 && pid < 4194305 && Math.floor(pid) === pid)) return null
    var timeout = Number(o.timeout)
    if (!(timeout >= 10 && timeout <= 120)) timeout = 30
    var tree = []
    if (Array.isArray(o.tree)) {
      for (var i = 0; i < o.tree.length && i < 64; i++) {
        var p = Number(o.tree[i])
        if (p > 1 && Math.floor(p) === p) tree.push(p)
      }
    }
    var command = String(o.command || "").replace(/[^\x20-\x7e]/g, "?").slice(0, 300)
    return { id: id, pid: pid, timeout: Math.floor(timeout), tree: tree, command: command }
  }

  function open(r) {
    closeTimer.stop()
    previewTimer.stop()
    previewMode = false
    request = r
    target = null
    noticeReason = ""
    secondsLeft = r.timeout
    phase = "scanning"
    Hyprland.refreshMonitors()
    Hyprland.refreshToplevels()
    // The refresh answers a moment later; look twice.
    findTimer.restart()
    safetyTimer.restart()
  }

  function openPreview() {
    closeTimer.stop()
    previewMode = true
    request = { id: "0", pid: 0, timeout: 30, tree: [], command: "pacman -Syu" }
    target = null
    noticeReason = ""
    secondsLeft = 30
    phase = "scanning"
    Hyprland.refreshMonitors()
    Hyprland.refreshToplevels()
    findTimer.restart()
    previewTimer.restart()
    safetyTimer.restart()
  }

  // A result that needs no answer: show it briefly, without the keyboard.
  function finish(result) {
    phase = result
    closeTimer.interval = result === "closed" ? 900 : 1600
    closeTimer.restart()
  }

  function hide() {
    closeTimer.stop()
    previewTimer.stop()
    safetyTimer.stop()
    previewMode = false
    phase = ""
    request = null
    target = null
  }

  function answer(allow) {
    if (!request || !interactive) return
    if (allow && phase !== "matched") return
    if (previewMode) { hide(); return }
    answerFile.setText("id=" + request.id + "\nanswer=" + (allow ? 1 : 2) + "\n")
    // Deny while the camera runs: end sudo now, as Ctrl+C in the terminal does.
    // sudo runs with your real user id, so you may signal it.
    if (!allow && phase === "scanning") Quickshell.execDetached(["/usr/bin/kill", "-INT", String(request.pid)])
    hide()
  }

  // The window whose process started sudo. Terminals such as Ghostty run all
  // their windows in one process: then take the one used last.
  function findTarget() {
    if (!request) return null
    var mon = overlay.targetMonitor
    var mipc = mon ? (mon.lastIpcObject || {}) : {}
    var active = mipc.activeWorkspace ? Number(mipc.activeWorkspace.id) : NaN
    var special = mipc.specialWorkspace ? Number(mipc.specialWorkspace.id) : NaN
    var list = Hyprland.toplevels ? Hyprland.toplevels.values : []
    var best = null
    for (var i = 0; i < list.length; i++) {
      var ipc = list[i].lastIpcObject
      if (!ipc) continue
      if (!root.previewMode && request.tree.indexOf(Number(ipc.pid)) < 0) continue
      var ws = ipc.workspace || {}
      var c = {
        x: Number(ipc.at ? ipc.at[0] : 0) - Number(mipc.x || 0),
        y: Number(ipc.at ? ipc.at[1] : 0) - Number(mipc.y || 0),
        w: Number(ipc.size ? ipc.size[0] : 0),
        h: Number(ipc.size ? ipc.size[1] : 0),
        cls: String(ipc["class"] || "").replace(/[^\x20-\x7e]/g, "").split(".").pop().slice(0, 40),
        ws: String(ws.name || ws.id || "").replace(/[^\x20-\x7e]/g, "").slice(0, 20),
        focus: ipc.focusHistoryID !== undefined ? Number(ipc.focusHistoryID) : 9999,
        onScreen: mon !== null && Number(ipc.monitor) === Number(mipc.id)
          && (Number(ws.id) === active || Number(ws.id) === special) && !ipc.hidden
      }
      if (root.previewMode && !c.onScreen) continue
      if (!best || (c.onScreen && !best.onScreen) || (c.onScreen === best.onScreen && c.focus < best.focus)) best = c
    }
    return best
  }

  // Transitions preview from scanning -> matched so users see both states.
  Timer {
    id: previewTimer
    interval: 1100
    onTriggered: if (root.previewMode && root.phase === "scanning") root.phase = "matched"
  }

  Timer {
    id: findTimer
    interval: 120
    property int tries: 0
    onTriggered: {
      root.target = root.findTarget()
      if (!root.target && root.interactive && tries < 3) { tries++; restart() } else tries = 0
    }
  }

  // Counts the Allow time down. pam-gate keeps its own clock; this one only shows it.
  Timer {
    interval: 1000
    repeat: true
    running: root.phase === "matched"
    onTriggered: {
      root.secondsLeft = Math.max(0, root.secondsLeft - 1)
      if (root.secondsLeft === 0) root.finish("timeout")
    }
  }

  // sudo ended some other way (killed, closed terminal): close at once.
  Timer {
    interval: 1000
    repeat: true
    running: root.interactive && !root.previewMode
    onTriggered: if (!aliveProc.running && root.request) {
      aliveProc.forId = root.request.id
      aliveProc.command = ["/usr/bin/test", "-d", "/proc/" + root.request.pid]
      aliveProc.running = true
    }
  }
  Process {
    id: aliveProc
    property string forId: ""
    onExited: function(exitCode) {
      if (exitCode !== 0 && root.request && root.request.id === forId && root.interactive) root.hide()
    }
  }

  // pam-gate gone without a word (killed, crashed): never hold the keyboard.
  Timer {
    id: safetyTimer
    interval: 90000
    onTriggered: if (root.interactive) root.hide()
  }

  Timer {
    id: closeTimer
    onTriggered: root.hide()
  }

  FileView {
    id: answerFile
    path: root.runtimeDir + "/face-unlock/sudo/answer"
    atomicWrites: true
    printErrors: false
  }

  // ------------------------------------------------------------------ view
  OverlayWindow {
    id: overlay
    shown: root.shown
    shownKeyboardFocus: root.interactive ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    // After a result, clicks go through to the windows below.
    mask: root.interactive ? null : passThrough
    WlrLayershell.namespace: "boeycorp-face-unlock-sudo"

    Region { id: passThrough }

    onTargetMonitorChanged: if (root.interactive) findTimer.restart()

    SudoStage {
      id: stage
      anchors.fill: parent
      prompt: root
      catalog: strings
      monitorIpc: overlay.targetMonitor ? (overlay.targetMonitor.lastIpcObject || {}) : ({})
    }
  }
}
