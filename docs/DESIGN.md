# Design & Architecture

## Components

| Component | Path | Runs as | Purpose |
|---|---|---|---|
| Plugin manifest | `manifest.json` | Quickshell (`omarchy-shell`) | Root Omarchy Quattro manifest (`bar-widget` + `service`), compatible with `omarchy plugin add` and the Omarchy Plugin Marketplace. |
| Bar widget & panel | `plugin/boeycorp.face-unlock/BarWidget.qml`, `FacePanel.qml`, `tabs/*`, `components/*` | user (inside `omarchy-shell`) | Bar icon and 5-tab settings panel (Overview, Unlock, Attention, Security, System). Reads state and invokes fixed `face-unlock` commands; cannot unlock the machine. |
| Sudo confirmation banner | `plugin/boeycorp.face-unlock/SudoPrompt.qml`, `SudoStage.qml`, `SudoBanner.qml`, `SudoButton.qml` | user (inside `omarchy-shell`) | Layer-shell overlay (`keepLoaded: true`) that drops from the bar, dims the screen, spotlights the calling terminal window, and requires an explicit **Allow** after a face match. |
| CLI | `bin/face-unlock` | user (elevates with `sudo` only for root ops) | Single entrypoint for setup, PAM management, enrollment, config, selftest, attention, snapshots, model pinning, and lock screen patching. |
| PAM gate | `lib/pam-gate` | user (lock screen) / root → drops to user (sudo) | Enforces every security policy (privacy mode, lid closed, lockdown, lockout, SSH refusal, sudo confirmation). Written in `bash -p`, drops root via `setpriv` before touching user files. |
| Shared library | `lib/common.sh` | both | Safe, non-executing `key = value` config parser with strict type/range validation and atomic `mv -fT` state writes. |
| PAM templates | `share/pam/face-unlock`, `omarchy-lock-fingerprint`, `sudo-snippet` | PAM | Single PAM include for face auth + 7-line sudo confirmation block. Never modifies `omarchy-lock-password`. |
| Lock screen patch | `lockscreen/face-unlock.patch`, `lockscreen/i18n/en.json` | Quickshell | Minimal unified diff applied onto upstream `$OMARCHY_PATH/shell/plugins/lock` to produce `boeycorp.lock`. |
| Update hook | `share/hooks/face-unlock.hook` | user | Omarchy `post-update.d` hook that rebuilds `boeycorp.lock` whenever Omarchy updates `omarchy.lock`, falling back cleanly to stock if the patch doesn't apply. |
| Attention daemon | `lib/attention.py`, `share/systemd/face-unlock-attention.service` | user (systemd user unit) | Opt-in IR presence watcher using YuNet (OpenCV). Opens camera for one frame per interval, never saves frames, skips while locked, on battery (unless enabled), or when camera is busy. |
| Pose guide | `lib/posecheck.py` | user | Guided 5-pose enrollment helper (`centre`, `left`, `right`, `up`, `down`) using YuNet facial landmarks. |
| Installer & uninstaller | `install.sh`, `uninstall.sh`, `Makefile`, `packaging/PKGBUILD` | user / `sudo` | Interactive idempotent installer, full uninstaller, standard `PREFIX`/`DESTDIR` Makefile, and Arch PKGBUILD. |

## Core design rules

1. **PAM makes every security decision.** `lib/pam-gate` enforces privacy mode, lid state, lockdown, lockout, and sudo confirmation before Howdy ever runs or succeeds. The QML UI only displays state — a shell restart or UI bug can never weaken a rule.
2. **One PAM include, untouched password stack.** All face rules live in `/etc/pam.d/face-unlock`. `/etc/pam.d/omarchy-lock-password` is never touched.
3. **Patch + post-update hook, not a fork.** The lock screen stays aligned with upstream Omarchy updates and falls back to stock automatically if upstream diverges.
4. **No PATH shims.** No fake `fprintd-list` or wrapped `omarchy-system-lock` binaries.
5. **Fail safe everywhere.** If the camera, Howdy, IR emitter, or shell banner fails, password authentication continues to work normally.

## Lock screen PAM flow

```
/etc/pam.d/omarchy-lock-fingerprint
  └─ include face-unlock
       1. pam-gate check    refuse: privacy mode, lid closed, lockdown, lockout
       2. pam_howdy         match -> skip step 3; real miss -> step 3; PAM_IGNORE -> skip 3 & 4
       3. pam-gate fail     increment failure count, start lockout at limit, return die
       4. pam-gate pass     reset failure count, return success
```

## Sudo PAM flow (opt-in)

```
/etc/pam.d/sudo  (7-line face-unlock block prepended before system-auth)
  1. pam-gate check         refuse: privacy mode, lid closed, lockdown, lockout (sends banner notice)
  2. pam-gate prompt        as root: inspect sudo process tree, refuse SSH/mosh
                            as user: open banner via shell IPC; no banner -> fall through to password
  3. pam_howdy              match -> jump to 6, miss -> 4, error/ignore -> 5
  4. pam-gate fail          count failure, banner "not recognized" -> fall through to password
  5. pam-gate abort         close banner -> fall through to password
  6. pam-gate confirm       banner switches to "matched", waits up to sudo_confirm_seconds for Allow
                            Allow -> step 7; Deny or timeout -> SIGINT to sudo (like Ctrl+C)
  7. pam-gate pass          reset failure count, return done (authenticated)
```

### Banner IPC protocol

| Direction | Mechanism | Payload |
|---|---|---|
| `pam-gate` → `SudoPrompt.qml` | `omarchy-shell boeycorp.face-unlock.sudo request\|update\|notice` | Bounded JSON (`id`, `pid`, `tree`, `command`, `timeout`), phase updates, or lockout/lockdown notices. |
| `SudoPrompt.qml` → `pam-gate` | `$XDG_RUNTIME_DIR/face-unlock/sudo/answer` (owner-only tmpfs, mode `700`) | Atomic write: `id=<N>` and `answer=1` (Allow) or `answer=2` (Deny). |

`SudoPrompt.qml` locates the requesting window by matching the `sudo` process tree PIDs against `Hyprland.toplevels`. For single-instance terminals (Ghostty, kitty), it selects the most recently focused window belonging to that process.

## Lock screen states

| State | Meaning |
|---|---|
| `waiting` | Grace period (`grace_seconds`) after a manual lock |
| `scanning` | Background PAM stack is running Howdy now |
| `ready` | Idle between scans |
| `matched` | Face recognized; unlocks in 350 ms |
| `rejected` | Face not recognized; shown for 1.2 s |
| `paused` | `scan_attempts` reached; press Enter on empty field to scan again |
| `lockout` | PAM gate refuses scans; displays live countdown |
| `lockdown` | Password only until the next unlock (`Super + Alt + L`) |

## Plugin distribution layouts

`face-unlock` supports both installation paths cleanly:

1. **Omarchy Plugin Store / `omarchy plugin add`:** Clones the repository root into `~/.config/omarchy/plugins/boeycorp.face-unlock/`. Root `manifest.json` points directly to `plugin/boeycorp.face-unlock/BarWidget.qml` and `plugin/boeycorp.face-unlock/SudoPrompt.qml`. `face-unlock setup` detects `.git` inside that directory and leaves it git-managed for `omarchy plugin update`.
2. **System install (`./install.sh`, `make install`, `PKGBUILD`):** `Makefile` copies `plugin/boeycorp.face-unlock/` to `$SHAREDIR/plugin/boeycorp.face-unlock/` and writes a self-contained `manifest.json` with stripped entry-point prefixes, which `face-unlock setup` copies into `~/.config/omarchy/plugins/boeycorp.face-unlock/`.

## Inspiration

Design ideas informed by `glance-linux`:
1. Display layer cannot unlock (status only).
2. Automatic lockout after repeated failures.
3. Patch + post-update hook instead of a fork.
4. Explicit threat model.
5. Head-pose guided enrollment.
6. End-to-end `selftest` command.
7. SHA-256 pinned detection models.
8. Opt-in attention mode.
