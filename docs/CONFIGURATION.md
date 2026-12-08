# Configuration

All user settings live in `~/.config/face-unlock/config` (mode `600`).

Manage settings from the Omarchy bar panel (**Face Unlock** icon → tabs **Unlock**, **Attention**, **Security**, **System**) or from the CLI:

```bash
face-unlock config list
face-unlock config get grace_seconds
face-unlock config set grace_seconds 5
face-unlock config reset
```

The config parser reads at most 200 lines (50 KiB) strictly as `key = value` pairs without executing shell code. Symlinks are refused. Any unknown key or out-of-range value is ignored and falls back to its safe default.

## Settings reference

| Key | Type & range | Default | Description |
|---|---|---|---|
| `enabled` | `bool` | `true` | Master switch. `false` enables privacy mode (pauses all face scans; enrolled models stay; password always works). |
| `grace_seconds` | `int` (`0–10`) | `4` | Seconds to wait after a manual lock before the first face scan starts, so locking doesn't immediately unlock again. |
| `scan_attempts` | `int` (`1–10`) | `2` | Maximum face scans per wake. After that the camera pauses; press **Enter** on an empty password field to scan again. |
| `lockout_failures` | `int` (`1–20`) | `5` | Consecutive failed face scans before automatic lockout starts. Resets to 0 on a match or `face-unlock lockout clear`. |
| `lockout_seconds` | `int` (`30–3600`) | `300` | Lockout duration in seconds (default 5 minutes). Password unlock still works during lockout. |
| `sounds` | `bool` | `true` | Play match/reject audio cues (`share/sounds/`). Automatically muted when Omarchy Do Not Disturb is on. |
| `snapshots` | `bool` | `false` | **Opt-in.** Take an RGB camera photo after repeated wrong passwords on the lock screen. Stored in `~/.local/state/face-unlock/snapshots` (mode `700`). |
| `snapshot_after` | `int` (`1–20`) | `3` | Number of wrong password entries before capturing a photo (when `snapshots = true`). |
| `snapshot_retention_days` | `int` (`1–365`) | `30` | Days to retain failed-attempt photos before automatic pruning on unlock. |
| `attention` | `bool` | `false` | **Opt-in.** Background user systemd service (`face-unlock-attention.service`) that periodically checks for a face via IR camera and locks the screen when you step away. |
| `attention_away_seconds` | `int` (`15–1800`) | `60` | Seconds with no face detected before attention mode locks the screen. |
| `attention_interval_seconds` | `int` (`2–60`) | `5` | Seconds between single-frame IR presence checks. The camera opens for one frame and closes immediately; no frame is ever saved. |
| `attention_on_battery` | `bool` | `false` | Allow attention mode to run on battery power. `false` pauses presence checks while unplugged. |
| `sudo_confirm_seconds` | `int` (`10–120`) | `30` | Seconds to click **Allow** (or press **Enter**) on the sudo confirmation banner after a face match before the request is automatically denied. |
| `ir_device` | `/dev/...` path | `/dev/v4l/by-path/pci-0000:00:14.0-usb-0:2:1.2-video-index0` | Stable V4L2 device path of the infrared camera (must not contain `..`). |
| `rgb_device` | `/dev/...` path | `/dev/v4l/by-path/pci-0000:00:14.0-usb-0:2:1.0-video-index0` | Stable V4L2 device path of the RGB camera (used only when `snapshots = true`). Without an `rgb_priority` list, if this camera is not connected, the first connected RGB camera takes the photo. |
| `ir_priority` | `none` or up to 4 by-path names, comma-separated | `none` | Rank order of the IR cameras, rank 1 first. Set it with `face-unlock camera priority ir`, not with `config set`: the command also writes the udev rule. See [More than one camera](#more-than-one-camera). |
| `rgb_priority` | `none` or up to 4 by-path names, comma-separated | `none` | Rank order of the RGB cameras for photos of failed attempts. Set it with `face-unlock camera priority rgb`. |

## Finding your camera paths

Never use volatile `/dev/videoN` numbers — their order can change across reboots. Use stable `/dev/v4l/by-path/` symlinks instead.

```bash
for p in /dev/v4l/by-path/*; do
  [[ $p == *usbv2* ]] && continue
  echo "$p -> $(readlink -f "$p")"
  v4l2-ctl -d "$p" --list-formats 2>/dev/null | grep -E "'[A-Z0-9 ]+'" | head -n 3
done
```

- Look for **`GREY`** (or `Y16`/`Y8`) — that is your **IR camera**.
- Look for **`MJPG`** or **`YUYV`** — that is your **RGB camera**.

Set both Howdy and `face-unlock` to your IR camera:

```bash
sudo howdy set device_path /dev/v4l/by-path/<your-ir-camera>
face-unlock config set ir_device /dev/v4l/by-path/<your-ir-camera>
face-unlock config set rgb_device /dev/v4l/by-path/<your-rgb-camera>
```

> `./install.sh` auto-detects both cameras and offers to configure them for you.

## More than one camera

Use a priority list when you have more than one IR camera (for example, a built-in camera and an external USB camera). Face unlock then uses the connected camera with the highest rank. If that camera goes away, the next rank takes over at once. If it comes back, it takes over again.

1. Show the cameras, their ranks, and the camera in use:

   ```bash
   face-unlock camera list
   ```

2. Set the order, rank 1 first. You can use the full path or the short name from the list:

   ```bash
   face-unlock camera priority ir pci-0000:00:14.0-usb-0:6.2:1.2-video-index0 pci-0000:00:14.0-usb-0:2:1.2-video-index0
   ```

3. Enroll your face on each IR camera. Face models from one camera can match badly on another camera:

   ```bash
   face-unlock enroll --camera pci-0000:00:14.0-usb-0:2:1.2-video-index0
   ```

4. Run `face-unlock selftest`. Make sure that the `IR priority`, `camera rule` and `Howdy camera` lines show `PASS`.

The RGB camera for photos of failed attempts uses the same command: `face-unlock camera priority rgb <path>...`.

You can also change the order in the bar panel: **System → Cameras**. Use the up and down buttons, then press **Apply order**. The buttons change only the order on the screen. **Apply order** sends all changed lists in one terminal, so `sudo` asks for the password one time. **Discard** goes back to the saved order.

**How it works:** Howdy reads one `device_path`, and the lock screen runs PAM as your user, so no part of face-unlock can choose a camera at scan time. Instead, `face-unlock camera priority` writes `/etc/udev/rules.d/70-face-unlock.rules`. In that rule, each ranked camera claims the same link, `/dev/v4l/by-id/face-unlock-ir`, with a different `link_priority`. udev gives the link to the connected camera with the highest priority. Howdy, attention mode, and the pose guide read that link.

| Command | Result |
|---|---|
| `face-unlock camera priority` | Shows both lists. |
| `face-unlock camera priority ir <path>...` | Sets the IR order (at most 4), writes the udev rule, sets `ir_device` to rank 1, and sets the Howdy `device_path` to `/dev/v4l/by-id/face-unlock-ir`. |
| `face-unlock camera priority ir clear` | Removes the IR list. Howdy goes back to `ir_device`. Without any list, the udev rule is removed. |
| `face-unlock camera sync` | Writes the udev rule again from the config. Use it if `selftest` shows a `camera rule` failure. |

The ranks follow the USB port, not the camera. If you plug a different camera into a ranked port, it gets that rank. Read [THREAT-MODEL.md](THREAT-MODEL.md#trust-boundaries) before you rank an external port.

## Recognition strictness (Howdy SFace threshold)

`howdy-next` matches faces with SFace cosine similarity (`sface_threshold` in `/etc/howdy/config.ini`). **A higher value is stricter** (fewer false accepts, more false rejects):

| Preset | `sface_threshold` | Command |
|---|---|---|
| Strict | `0.75` | `face-unlock sensitivity strict` |
| Balanced (default) | `0.6942` | `face-unlock sensitivity balanced` |
| Lenient | `0.64` | `face-unlock sensitivity lenient` |
| Custom (`0.5–0.95`) | e.g. `0.72` | `face-unlock sensitivity 0.72` |

You can also adjust this from the bar panel under **Unlock → Recognition strictness**.

## Hyprland keybindings

Add these to `~/.config/hypr/bindings.lua` to bind normal lock and password-only lockdown:

```lua
hl.unbind("SUPER + CTRL + L")
o.bind("SUPER + CTRL + L", "Lock system", "face-unlock lock")
o.bind("SUPER + ALT + L", "Lockdown (password only)", "face-unlock lock --panic")
```

- **`Super + Ctrl + L`**: normal lock (clears any previous lockdown flag if unlocked, then invokes `omarchy-system-lock`).
- **`Super + Alt + L`**: lockdown / panic lock (writes `/run/user/<uid>/face-unlock/lockdown`, invalidates cached `sudo` credentials with `sudo -K`, and locks — face unlock stays disabled until the next password unlock).

## Panel keyboard shortcuts

When the Face Unlock bar panel is open:

| Key | Action |
|---|---|
| `1` – `5` | Switch between Overview, Unlock, Attention, Security, and System tabs |
| `r` | Refresh status and re-run self-test |
| `↑` / `↓` or `j` / `k` | Scroll the current tab |
| `Esc` or `q` | Close the panel |
| Left click bar icon | Open **Overview** tab |
| Right click bar icon | Open **Unlock** tab |

## Sudo confirmation banner shortcuts

When face for `sudo` is enabled (`face-unlock pam sudo on`):

| Key | Action |
|---|---|
| `Enter` | **Allow** (only active after your face has matched) |
| `Esc` | **Deny** (cancels the `sudo` process immediately, as Ctrl+C does) |
