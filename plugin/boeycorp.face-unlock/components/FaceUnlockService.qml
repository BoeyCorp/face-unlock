import QtQuick
import Quickshell
import Quickshell.Io

// One source of face-unlock state for the bar card and the settings window.
// It only reads state and runs the root-owned `face-unlock` binary at a fixed
// system path (/usr/local/bin/face-unlock or /usr/bin/face-unlock), never via
// bare PATH lookup. The PAM gate enforces every rule, so nothing here can
// unlock the computer or weaken a rule.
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
  property bool _selftestQueued: false
  // Verified root-owned executable path, or "" if not installed.
  property string cliPath: ""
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
  readonly property string omarchyBinDir: "/usr/share/omarchy/bin"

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

  function _startRefresh() {
    if (svc.cliPath === "") return
    if (statusProc.running) { refreshPending = true; return }
    statusProc.command = full ? [svc.cliPath, "status", "--json", "--full"] : [svc.cliPath, "status", "--json"]
    statusProc.running = true
  }

  function refresh() {
    if (svc.cliPath === "") {
      if (!resolveProc.running) resolveProc.running = true
      return
    }
    _startRefresh()
  }

  function runSelftest() {
    if (svc.cliPath === "") {
      _selftestQueued = true
      if (!resolveProc.running) resolveProc.running = true
      return
    }
    if (selftestProc.running) return
    selftestRunning = true
    selftestProc.command = [svc.cliPath, "selftest", "--json"]
    selftestProc.running = true
  }

  // Values come only from fixed keys in the UI and from integer steppers.
  function setConfig(key, value) {
    if (busy || svc.cliPath === "") return
    busy = true
    errorText = ""
    setProc.command = [svc.cliPath, "config", "set", key, String(value)]
    setProc.running = true
  }

  function run(args) {
    if (svc.cliPath === "") return
    Quickshell.execDetached([svc.cliPath].concat(args))
    delayedRefresh.restart()
  }

  // Trigger the shell-local sudo banner preview directly (no sudo, no CLI dependency).
  function previewSudo() {
    Quickshell.execDetached([svc.omarchyBinDir + "/omarchy-shell", "boeycorp.face-unlock.sudo", "preview"])
  }

  // For actions that need sudo or show output: a floating terminal.
  // `command` is always a fixed string from this plugin, never user text.
  // Rewrites fixed `face-unlock` invocations to the verified root-owned path.
  function runInTerminal(command) {
    var cmd = String(command || "")
    if (svc.cliPath !== "") {
      cmd = cmd.replace(/(^|&&\s*|then\s+)face-unlock\b/g, "$1" + svc.cliPath)
    }
    Quickshell.execDetached([svc.omarchyBinDir + "/omarchy-launch-floating-terminal-with-presentation", cmd])
    delayedRefresh.interval = 4000
    delayedRefresh.restart()
  }

  property bool _ready: false
  onFullChanged: if (_ready && full && autoRefresh) refresh()
  // Test harnesses set this false and fill `status` themselves.
  property bool autoRefresh: true
  Component.onCompleted: { _ready = true; if (autoRefresh) refresh() }

  // Verify a root-owned, non-symlink face-unlock binary in standard system paths.
  Process {
    id: resolveProc
    command: ["/usr/bin/bash", "-c",
      "for p in /usr/local/bin/face-unlock /usr/bin/face-unlock; do " +
      "[ -f \"$p\" ] && [ -x \"$p\" ] && [ ! -L \"$p\" ] && [ \"$(/usr/bin/stat -c %u -- \"$p\")\" = 0 ] && { printf '%s' \"$p\"; exit 0; }; " +
      "done; exit 1"]
    stdout: StdioCollector { id: resolveOut; waitForEnd: true }
    onExited: function(exitCode) {
      var p = exitCode === 0 ? String(resolveOut.text || "").trim() : ""
      svc.cliPath = (p === "/usr/local/bin/face-unlock" || p === "/usr/bin/face-unlock") ? p : ""
      if (svc.cliPath !== "") {
        svc._startRefresh()
        if (svc._selftestQueued) { svc._selftestQueued = false; svc.runSelftest() }
      } else {
        svc.status = null
        svc.selftest = null
        svc.selftestRunning = false
        svc._selftestQueued = false
      }
    }
  }

  Process {
    id: statusProc
    stdout: StdioCollector { id: statusOut; waitForEnd: true }
    onExited: function(exitCode) {
      var parsed = null
      if (exitCode === 0) {
        try { parsed = JSON.parse(String(statusOut.text || "")) } catch (e) { parsed = null }
      } else {
        // Re-check binary location on next refresh if the binary was moved/removed.
        svc.cliPath = ""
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
