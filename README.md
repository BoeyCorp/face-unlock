<img src="assets/icon.svg" width="64" height="64" alt="">

# face-unlock

Face unlock for the Omarchy lock screen on the Surface Laptop Studio. It uses
Howdy and the IR camera.

Face unlock is a convenience feature. It is not stronger than your password.
Read [docs/THREAT-MODEL.md](docs/THREAT-MODEL.md) before you use it.

## What it does

| Feature | How |
|---|---|
| Hands-free unlock | Howdy runs in the background PAM stack of the lock screen. The password field stays ready. |
| Grace period | No face scan for `grace_seconds` (default 4) after a lock. |
| Scan limit | After `scan_attempts` misses (default 2), the camera stops. Press Enter on an empty field to scan again. |
| Lockout | After `lockout_failures` failed scans (default 5), face unlock stops for `lockout_seconds` (default 300). |
| Lockdown | `face-unlock lock --panic` (`Super + Alt + L`): password only until the next unlock. Also clears cached sudo credentials. |
| Lid check | No face scan while the lid is closed. |
| Pose-guided enrollment | `face-unlock enroll` captures 5 head poses and checks each angle first. |
| Self-test | `face-unlock selftest` checks every part and prints PASS, WARN or FAIL. |
| Model pins | `face-unlock models pin` and `models verify` check the SHA-256 hashes of the Howdy models. |
| Attention mode | Off by default. Locks the screen when no face is seen. Turn on in the bar widget or with `face-unlock attention on`. |
| Photos of failed attempts | Off by default. A photo after repeated wrong passwords, kept 30 days, folder mode 700. |
| Face for sudo | Off by default (`face-unlock pam sudo on`). A banner drops from the bar, dims the screen and lights the window that ran sudo. After a face match, press Enter (Allow) or Esc (Deny). No answer in `sudo_confirm_seconds` (default 30) denies. Without the banner, sudo asks for the password. |

## Design rules

1. **PAM makes every decision.** The `pam-gate` script checks lockdown, lockout, the lid
   and privacy mode before Howdy runs. The lock screen only shows the state. A shell
   restart cannot weaken a rule.
2. **One PAM include.** All face lines are in `/etc/pam.d/face-unlock`. Other stacks
   include it. The password stack `omarchy-lock-password` never changes.
3. **A patch, not a fork.** The lock screen is the upstream `omarchy.lock` plugin plus
   `lockscreen/face-unlock.patch`. An Omarchy post-update hook builds it again after
   each update. If the patch does not apply, the upstream lock screen stays in use.
4. **No shims.** No fake `fprintd-list`, and no copy of `omarchy-system-lock` in `PATH`.
5. **Fail safe.** If the camera, Howdy or this tool fails, password unlock still works.

## Install

1. Install the packages:
   ```bash
   yay -S howdy-next linux-enable-ir-emitter jq ffmpeg v4l-utils python-opencv
   sudo howdy download-models
   sudo linux-enable-ir-emitter configure -m -g
   sudo systemctl enable --now linux-enable-ir-emitter.service
   ```
2. Set Howdy to the IR camera (a stable path, not `/dev/video2`):
   ```bash
   sudo howdy set device_path /dev/v4l/by-path/pci-0000:00:14.0-usb-0:2:1.2-video-index0
   ```
3. Install face-unlock:
   ```bash
   ./install.sh
   ```
4. Open a root shell (`sudo -i`) in a second terminal. Keep it open.
5. Install the PAM include, enroll, and pin the models:
   ```bash
   face-unlock pam enable
   face-unlock enroll
   face-unlock models pin
   ```
6. Put the widget on the bar and restart the shell:
   ```bash
   omarchy bar put boeycorp.face-unlock --section right
   omarchy restart shell
   ```
7. Run the self-test:
   ```bash
   face-unlock selftest
   ```
8. Bind the keys in `~/.config/hypr/bindings.lua`:
   ```lua
   hl.unbind("SUPER + CTRL + L")
   o.bind("SUPER + CTRL + L", "Lock system", "face-unlock lock")
   o.bind("SUPER + ALT + L", "Lockdown (password only)", "face-unlock lock --panic")
   ```

## Settings

Everything is in one panel on the bar icon, in the same layout as the Agent Hub plugin.

| Tab | What |
|---|---|
| Overview | Status, alerts with one action each, Face unlock and Attention mode switches, health (self-test), quick actions |
| Unlock | Privacy mode, grace period, scans per wake, strictness, enrolled faces, sounds, lock screen preview |
| Attention | Attention mode (off by default), away time, check interval, battery |
| Security | Lockout, lockdown, photos of failed attempts (off by default), face for sudo |
| System | Cameras, PAM, lock screen patch, model pins, config file |

- Left click opens the Overview tab. Right click opens the Unlock tab.
- In the panel: press 1–5 to pick a tab, r to refresh, the arrow keys or j/k to scroll, and Esc to close.
- `face-unlock settings` opens the panel from a terminal.
- Actions that need root (marked **sudo**) open a floating terminal for the password.

## Commands

Run `face-unlock help`. The settings are in `~/.config/face-unlock/config`.
Change them with `face-unlock config set <key> <value>`.

## Test

```bash
make test
```

The tests check the config parser, the PAM gate, the patch, the QML text format,
the string keys, shellcheck and the Python syntax.

To compile the patched lock screen QML without creating it:

```bash
tests/compile-lock.sh
```

To render the real bar card and settings window with mock data (needs a running
Omarchy session):

```bash
tests/render-ui.sh            # writes mockups/qml/*.png
```

To preview each lock screen state without a lock:

```bash
omarchy-shell lock previewFace scanning   # ready, waiting, matched, rejected, paused, lockout, lockdown
```

## Remove

```bash
./uninstall.sh
```
