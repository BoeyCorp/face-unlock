pragma Singleton
import QtQuick

QtObject {
  readonly property var system: ({
    sensitivity: "0.6942", upstreamHash: "fb3ed11b8726334a", builtFrom: "fb3ed11b8726334a", lockscreenMatches: true,
    modelsPinned: false, updateHook: true, irEmitter: true, sudoFace: false, opencv: true, howdy: true,
    cameras: [
      { path: "/dev/v4l/by-path/pci-0000:00:14.0-usb-0:2:1.2-video-index0", device: "/dev/video2", card: "Surface Camera Front: IR", format: "GREY",
        kind: "ir", present: true, irRank: 2, rgbRank: 0, active: "", enrolled: true },
      { path: "/dev/v4l/by-path/pci-0000:00:14.0-usb-0:6.2:1.2-video-index0", device: "/dev/video6", card: "Lenovo 510 Camera: IR", format: "GREY",
        kind: "ir", present: true, irRank: 1, rgbRank: 0, active: "ir", enrolled: false },
      { path: "/dev/v4l/by-path/pci-0000:00:14.0-usb-0:2:1.0-video-index0", device: "/dev/video0", card: "Surface Camera Front: RGB", format: "MJPG",
        kind: "rgb", present: true, irRank: 0, rgbRank: 0, active: "rgb", enrolled: false },
      { path: "/dev/v4l/by-path/pci-0000:00:14.0-usb-0:6.2:1.0-video-index0", device: "/dev/video4", card: "Lenovo 510 Camera: RGB", format: "MJPG",
        kind: "rgb", present: true, irRank: 0, rgbRank: 0, active: "", enrolled: false }
    ],
    recentSnapshots: [], snapshotCount: 0,
    profiles: [
      { id: 0, date: "2026-12-01 10:02:11", label: "boey-centre" }, { id: 1, date: "2026-12-01 10:02:30", label: "boey-left" },
      { id: 2, date: "2026-12-01 10:02:49", label: "boey-right" }, { id: 3, date: "2026-12-01 10:03:05", label: "boey-up" },
      { id: 4, date: "2026-12-01 10:03:22", label: "boey-down" }
    ],
    configPath: "/home/user/.config/face-unlock/config", snapshotDir: "", version: "2.0.1"
  })
  readonly property var config: ({
    enabled: true, grace_seconds: 4, scan_attempts: 2, lockout_failures: 5, lockout_seconds: 300, sounds: true,
    snapshots: false, snapshot_after: 3, snapshot_retention_days: 30, attention: false, attention_away_seconds: 60,
    attention_interval_seconds: 5, attention_on_battery: false,
    ir_device: "/dev/v4l/by-path/pci-0000:00:14.0-usb-0:2:1.2-video-index0",
    rgb_device: "/dev/v4l/by-path/pci-0000:00:14.0-usb-0:2:1.0-video-index0",
    ir_priority: "/dev/v4l/by-path/pci-0000:00:14.0-usb-0:6.2:1.2-video-index0,/dev/v4l/by-path/pci-0000:00:14.0-usb-0:2:1.2-video-index0",
    rgb_priority: "none"
  })
  readonly property var normal: ({ enabled: true, pam: true, enrolled: true, lockscreen: true, lockscreenMatches: true, lockdown: false,
    lockoutSeconds: 0, failures: 0, newSnapshots: 0, attention: false, attentionRunning: false, present: null,
    config: config, system: system })
  readonly property var alert: ({ enabled: true, pam: true, enrolled: true, lockscreen: true, lockscreenMatches: false, lockdown: false,
    lockoutSeconds: 238, failures: 5, newSnapshots: 1, attention: false, attentionRunning: false, present: null,
    config: config, system: Object.assign({}, system, { lockscreenMatches: false, upstreamHash: "0a1b2c3d4e5f6789" }) })
  readonly property var attentionOn: ({ enabled: true, pam: true, enrolled: true, lockscreen: true, lockscreenMatches: true, lockdown: false,
    lockoutSeconds: 0, failures: 0, newSnapshots: 0, attention: true, attentionRunning: true, present: true,
    config: Object.assign({}, config, { attention: true }), system: system })
  readonly property var securitySample: ({ enabled: true, pam: true, enrolled: true, lockscreen: true, lockscreenMatches: true, lockdown: false,
    lockoutSeconds: 0, failures: 2, newSnapshots: 0, attention: false, attentionRunning: false, present: null,
    config: config, system: system })
  readonly property var selftest: ({ fails: 0, warns: 1, checks: [
    { result: "PASS", check: "howdy", detail: "/usr/bin/howdy" },
    { result: "PASS", check: "models dir", detail: "present" },
    { result: "WARN", check: "model hashes", detail: "not pinned (face-unlock models pin)" },
    { result: "PASS", check: "enrolled", detail: "boey" },
    { result: "PASS", check: "IR camera", detail: "/dev/video2 (GREY)" },
    { result: "PASS", check: "IR emitter", detail: "service active" },
    { result: "PASS", check: "PAM include", detail: "/etc/pam.d/face-unlock" },
    { result: "PASS", check: "password stack", detail: "password only" },
    { result: "PASS", check: "lock screen", detail: "boeycorp.lock matches upstream" },
    { result: "PASS", check: "update hook", detail: "installed" }
  ] })
}
