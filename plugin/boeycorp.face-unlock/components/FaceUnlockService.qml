import QtQuick
import Quickshell
import Quickshell.Io

// One source of face-unlock state for the bar card and the settings window.
// It only reads state and runs `face-unlock` commands. The PAM gate enforces
// every rule, so nothing here can unlock the computer or weaken a rule.
Item {
  id: svc
  visible: false

  // true while the settings window is open: ask for camera, PAM and model data too.
  property bool full: false
  property var status: null
  property var selftest: null
  property bool selftestRunning: false
  property bool busy: false
  property string errorText: ""
  property int lockoutLeft: 0
  property bool refreshPending: false
  // Latest attention.json: { state, present, lastSeen }, or null.
  property var attention: null
  // attention.json wins whenever it exists, even with present = null (paused,
  // battery, camera busy). status.present is only a fallback without it.
  readonly property var present: {
    if (attention !== null) return (attention.present === true || attention.present === false) ? attention.present : null
    if (status && (status.present === true || status.present === false)) return status.present
    return null
  }
  // The runtime dir may not exist at login. `face-unlock status` creates it;
  // after the first answer, re-arm the watches on files inside it.
  property bool watchesArmed: false

  readonly property string home: Quickshell.env("HOME")
  readonly property string runtimeDir: Quickshell.env("XDG_RUNTIME_DIR")

  readonly property bool available: status !== null
  readonly property var config: status && status.config ? status.config : ({})
  readonly property var system: status && status.system ? status.system : ({})
  readonly property bool installed: status !== null && status.pam === true
  readonly property bool enrolled: status !== null && status.enrolled === true
  readonly property bool enabled: config.enabled === true
  readonly property bool lockdown: status !== null && status.lockdown === true
  readonly property bool attentionOn: config.attention === true
  readonly property bool attentionRunning: status !== null && status.attentionRunning === true
  readonly property int failures: status ? Number(status.failures) || 0 : 0
  readonly property int newSnapshots: status ? Number(status.newSnapshots) || 0 : 0
  readonly property bool lockscreenApplied: status !== null && status.lockscreen === true
  // From the short status too, so the bar card can show the rebuild alert.
  readonly property bool lockscreenOutdated: lockscreenApplied && status.lockscreenMatches === false
  readonly property int selftestFails: selftest ? Number(selftest.fails) || 0 : 0
  readonly property int selftestWarns: selftest ? Number(selftest.warns) || 0 : 0
  readonly property int selftestTotal: selftest && selftest.checks ? selftest.checks.length : 0
  readonly property int selftestPasses: {
    if (!selftest || !selftest.checks) return 0
    var n = 0
    for (var i = 0; i < selftest.checks.length; i++) if (selftest.checks[i].result === "PASS") n++
    return n
  }

  // "ready", "paused", "lockout", "setup", "enroll", "missing"
  readonly property string state: {
    if (status === null) return "missing"
    if (!installed) return "setup"
    if (!enrolled) return "enroll"
    if (!enabled) return "paused"
    if (lockoutLeft > 0) return "lockout"
    return "ready"
  }

  function clock(seconds) {
    var m = Math.floor(seconds / 60), s = seconds % 60
    return m + ":" + (s < 10 ? "0" : "") + s
  }

  function refresh() {
    if (statusProc.running) { refreshPending = true; return }
    statusProc.command = full ? ["face-unlock", "status", "--json", "--full"] : ["face-unlock", "status", "--json"]
    statusProc.running = true
  }

  function runSelftest() {
    if (selftestProc.running) return
    selftestRunning = true
    selftestProc.running = true
  }

  // Values come only from fixed keys in the UI and from integer steppers.
  function setConfig(key, value) {
    if (busy) return
    busy = true
    errorText = ""
    setProc.command = ["face-unlock", "config", "set", key, String(value)]
    setProc.running = true
  }

  function run(args) {
    Quickshell.execDetached(["face-unlock"].concat(args))
    delayedRefresh.restart()
  }

  // For actions that need sudo or show output: a floating terminal.
  // `command` is always a fixed string from this plugin, never user text.
  function runInTerminal(command) {
    Quickshell.execDetached(["omarchy-launch-floating-terminal-with-presentation", command])
    delayedRefresh.interval = 4000
    delayedRefresh.restart()
  }

  property bool _ready: false
  onFullChanged: if (_ready && full && autoRefresh) refresh()
  // Test harnesses set this false and fill `status` themselves.
  property bool autoRefresh: true
  Component.onCompleted: { _ready = true; if (autoRefresh) refresh() }

  Process {
    id: statusProc
    stdout: StdioCollector { id: statusOut; waitForEnd: true }
    onExited: function(exitCode) {
      var parsed = null
      if (exitCode === 0) {
        try { parsed = JSON.parse(String(statusOut.text || "")) } catch (e) { parsed = null }
      }
      svc.status = parsed
      if (parsed && !svc.watchesArmed) {
        svc.watchesArmed = true
        stateFile.reload(); failuresFile.reload(); unviewedFile.reload(); attentionFile.reload()
      }
      svc.lockoutLeft = parsed ? Math.max(0, Math.min(3600, Number(parsed.lockoutSeconds) || 0)) : 0
      if (svc.refreshPending) { svc.refreshPending = false; svc.refresh() }
    }
  }

  Process {
    id: selftestProc
    command: ["face-unlock", "selftest", "--json"]
    onRunningChanged: if (!running) svc.selftestRunning = false
    stdout: StdioCollector { id: selftestOut; waitForEnd: true }
    onExited: function(exitCode) {
      // selftest exits 1 when a check fails; the JSON is still valid.
      try { svc.selftest = JSON.parse(String(selftestOut.text || "")) } catch (e) { svc.selftest = null }
      svc.selftestRunning = false
    }
  }

  Process {
    id: setProc
    onRunningChanged: if (!running) svc.busy = false
    stderr: StdioCollector { id: setErr; waitForEnd: true }
    onExited: function(exitCode) {
      svc.busy = false
      if (exitCode !== 0) svc.errorText = String(setErr.text || "").trim().slice(0, 200)
      svc.refresh()
      if (svc.full) svc.runSelftest()
    }
  }

  Timer {
    id: delayedRefresh
    interval: 800
    repeat: false
    onTriggered: { interval = 800; svc.refresh() }
  }

  // Counts a lockout down. Runs only while one is active.
  Timer {
    interval: 1000
    repeat: true
    running: svc.lockoutLeft > 0
    onTriggered: {
      svc.lockoutLeft = Math.max(0, svc.lockoutLeft - 1)
      if (svc.lockoutLeft === 0) svc.refresh()
    }
  }

  // Follow changes from a terminal or the lock screen, without polling.
  FileView {
    path: svc.autoRefresh ? (svc.home + "/.config/face-unlock/config") : ""
    watchChanges: svc.autoRefresh
    printErrors: false
    onFileChanged: { reload(); svc.refresh(); if (svc.full) svc.runSelftest() }
  }
  FileView {
    id: stateFile
    path: svc.autoRefresh ? (svc.runtimeDir + "/face-unlock/state") : ""
    watchChanges: svc.autoRefresh
    printErrors: false
    onFileChanged: { reload(); svc.refresh(); if (svc.full) svc.runSelftest() }
  }
  FileView {
    id: unviewedFile
    path: svc.autoRefresh ? (svc.home + "/.local/state/face-unlock/unviewed-snapshots") : ""
    watchChanges: svc.autoRefresh
    printErrors: false
    onFileChanged: { reload(); svc.refresh(); if (svc.full) svc.runSelftest() }
  }
  FileView {
    id: failuresFile
    path: svc.autoRefresh ? (svc.runtimeDir + "/face-unlock/password-failures") : ""
    watchChanges: svc.autoRefresh
    printErrors: false
    onFileChanged: { reload(); svc.refresh(); if (svc.full) svc.runSelftest() }
  }
  // attention.py rewrites this every few seconds. Read it here instead of
  // running `face-unlock status` on each write.
  FileView {
    id: attentionFile
    path: svc.autoRefresh ? (svc.runtimeDir + "/face-unlock/attention.json") : ""
    watchChanges: svc.autoRefresh
    printErrors: false
    onFileChanged: reload()
    onLoaded: {
      if (!svc.autoRefresh) return
      var parsed = null
      try { parsed = JSON.parse(String(text() || "").slice(0, 4096)) } catch (e) { parsed = null }
      svc.attention = parsed && typeof parsed === "object" ? parsed : null
    }
    onLoadFailed: {
      // The file went away (service stopped): read the real state again.
      if (svc.autoRefresh && svc.attention !== null) { svc.attention = null; svc.refresh() }
    }
  }
}
