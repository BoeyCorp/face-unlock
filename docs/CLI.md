# CLI Reference

Every action available in the Omarchy bar panel is also available via the `face-unlock` CLI.

```
face-unlock <command> [args]
```

## Setup & diagnostics

| Command | Root? | Description |
|---|---|---|
| `face-unlock setup` | No | Installs user config, post-update hook, attention systemd unit, patched lock screen (`boeycorp.lock`), and bar plugin (preserving git-managed plugins installed via `omarchy plugin add`). |
| `face-unlock status [--json [--full]]` | No | Prints current status. `--json` emits machine-readable status; `--full` adds camera list, PAM state, lock screen hash, snapshots, and enrolled profiles. |
| `face-unlock selftest [--json]` | No | Runs end-to-end checks on Howdy, models, IR/RGB cameras, IR emitter, PAM stacks, lock screen patch, update hook, config, attention service, and snapshot permissions. Exits `0` if 0 failures, `1` otherwise. |
| `face-unlock settings` | No | Opens the Face Unlock bar panel directly on the **Unlock** tab via shell IPC. |
| `face-unlock version` | No | Prints the installed `face-unlock` version. |

## Lock & security

| Command | Root? | Description |
|---|---|---|
| `face-unlock lock` | No | Clears any stale lockdown flag (when unlocked) and calls `omarchy-system-lock`. |
| `face-unlock lock --panic` | No | Enables password-only lockdown until the next unlock, runs `sudo -K` to clear cached sudo credentials, and locks the screen. Alias: `--lockdown`, `-p`. |
| `face-unlock lockout [status\|clear]` | No | Prints remaining lockout seconds or clears failed scan counter & active lockout. |
| `face-unlock pam status` | No | Shows whether `/etc/pam.d/face-unlock` is installed and whether face for `sudo` is enabled. |
| `face-unlock pam enable` | **sudo** | Installs `/etc/pam.d/face-unlock` and replaces `/etc/pam.d/omarchy-lock-fingerprint` (backing up the original). Never touches `/etc/pam.d/omarchy-lock-password`. |
| `face-unlock pam disable` | **sudo** | Removes face from `sudo` (if enabled), restores the backed-up `omarchy-lock-fingerprint`, and removes `/etc/pam.d/face-unlock`. |
| `face-unlock pam sudo on\|off` | **sudo** | Opt-in toggle for face-authenticated `sudo` with the interactive **Allow** confirmation banner. Prompts for explicit `yes` confirmation when turning on. |
| `face-unlock models pin` | **sudo** | Records SHA-256 hashes of Howdy's detection/recognition models to `/etc/face-unlock/models.sha256`. Run immediately after `sudo howdy download-models`. |
| `face-unlock models verify` | **sudo** | Verifies installed Howdy models against `/etc/face-unlock/models.sha256`. Exits `2` if no pins exist, `1` on mismatch. |

## Enrollment & tuning

| Command | Root? | Description |
|---|---|---|
| `face-unlock enroll [--no-guide] [--camera <path>]` | **sudo** | Captures 5 head poses (`centre`, `left`, `right`, `up`, `down`) using the YuNet pose guide (`lib/posecheck.py`) to verify each angle before Howdy records it. Pass `--no-guide` for manual prompts. Pass `--camera` to enroll on one IR camera: Howdy uses that camera during the enrollment, and the model labels get a 4-character camera tag. |
| `face-unlock profiles list [--json]` | **sudo** | Lists enrolled Howdy models for the current user and updates the local cache (`~/.local/state/face-unlock/profiles.json`) read by the bar panel. |
| `face-unlock profiles cached` | No | Prints the cached profile list JSON without invoking `sudo`. |
| `face-unlock profiles remove <id>` | **sudo** | Deletes one enrolled Howdy face model by numeric ID and refreshes the cache. |
| `face-unlock sensitivity [strict\|balanced\|lenient\|<0.5-0.95>]` | **sudo** (on set) | Reads or sets Howdy's `sface_threshold`. Higher values are stricter. |
| `face-unlock camera list [--json]` | No | Lists the cameras with their kind (`ir`, `rgb`), rank, the camera in use, and the IR enrollment state. Ranked cameras that are not connected show as `(not connected)`. |
| `face-unlock camera test [<path>]` | **sudo** | Launches `sudo howdy test` to preview live IR camera face tracking. With a path, tests that camera (`howdy test --device`). |
| `face-unlock camera priority [ir\|rgb] [clear \| <path>...]` | **sudo** to set | Without a path, shows the order. With paths, sets the rank order (at most 4, rank 1 first), writes `/etc/udev/rules.d/70-face-unlock.rules`, and points Howdy at `/dev/v4l/by-id/face-unlock-ir`. `clear` removes the list. See [CONFIGURATION.md](CONFIGURATION.md#more-than-one-camera). |
| `face-unlock camera sync` | **sudo** | Writes the udev camera rule again from the config and checks the Howdy `device_path`. |
| `face-unlock sound test match\|reject` | No | Plays the match or reject audio cue. |

## Configuration, attention & snapshots

| Command | Root? | Description |
|---|---|---|
| `face-unlock config [list\|get <k>\|set <k> <v>\|reset\|path]` | No | Reads, updates, or resets `~/.config/face-unlock/config` with strict type & range validation. |
| `face-unlock attention [on\|off\|toggle\|status]` | No | Enables, disables, toggles, or inspects the background IR presence-detection service (`face-unlock-attention.service`). |
| `face-unlock snapshots [list\|open\|purge]` | No | Lists failed-attempt photos, opens the snapshot folder, or deletes all snapshots. `list` and `open` clear the unread badge count. |

## Lock screen & internal hooks

| Command | Root? | Description |
|---|---|---|
| `face-unlock lockscreen [status\|apply\|remove]` | No | Checks, builds/rebuilds (`omarchy.lock` + `lockscreen/face-unlock.patch` → `boeycorp.lock`), or removes the patched lock screen plugin and restores stock `omarchy.lock`. |
| `face-unlock preview [state\|sudo]` | No | Previews a lock screen face state (`scanning`, `ready`, `waiting`, `matched`, `rejected`, `paused`, `lockout`, `lockdown`) or a safe sample of the `sudo` confirmation banner (`sudo`) without locking or running `sudo`. |
| `face-unlock probe` | No | Internal helper queried by the patched lock screen (replaces legacy `fprintd-list` shim). |
| `face-unlock hook <event>` | No | Internal helper called by the lock screen (`unlocked [face\|password]`, `password-failed`, `face-failed`). Cannot unlock anything. |

## Shell IPC targets

The Omarchy shell plugin exposes two IPC targets via `omarchy-shell`:

```bash
# Bar panel control
omarchy-shell boeycorp.face-unlock open
omarchy-shell boeycorp.face-unlock close
omarchy-shell boeycorp.face-unlock toggle
omarchy-shell boeycorp.face-unlock settings
omarchy-shell boeycorp.face-unlock settingsTab overview   # overview|unlock|attention|security|system

# Sudo confirmation banner (used by lib/pam-gate)
omarchy-shell boeycorp.face-unlock.sudo preview
omarchy-shell boeycorp.face-unlock.sudo request '<json>'
omarchy-shell boeycorp.face-unlock.sudo update <id> <matched|rejected|timeout|closed>
omarchy-shell boeycorp.face-unlock.sudo notice <lockdown|lockout>
```
