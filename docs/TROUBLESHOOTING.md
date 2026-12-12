# Troubleshooting

Start with the built-in self-test — it inspects every component and prints actionable hints for any `WARN` or `FAIL`:

```bash
face-unlock selftest
```

---

## Camera & IR emitter issues

### IR camera not found or wrong `/dev/videoN`
Device numbers (`/dev/video0`, `/dev/video2`) can shift between boots. Always use a stable path under `/dev/v4l/by-path/`:

```bash
for p in /dev/v4l/by-path/*; do
  [[ $p == *usbv2* ]] && continue
  echo "$p -> $(readlink -f "$p")"
  v4l2-ctl -d "$p" --list-formats 2>/dev/null | head -n 5
done
```

Pick the path with pixel format `GREY` and apply it to both Howdy and `face-unlock`:

```bash
sudo howdy set device_path /dev/v4l/by-path/<your-ir-camera>
face-unlock config set ir_device /dev/v4l/by-path/<your-ir-camera>
```

If you have more than one IR camera, use a priority list instead: `face-unlock camera priority ir <path>...`. See [CONFIGURATION.md](CONFIGURATION.md#more-than-one-camera).

### Face unlock uses the wrong camera (more than one IR camera)

1. Run `face-unlock camera list`. The `ACTIVE` column shows the camera in use.
2. If the order is wrong, set it again: `face-unlock camera priority ir <path>...`.
3. Run `face-unlock selftest`. If `camera rule` or `Howdy camera` shows `FAIL`, run `face-unlock camera sync`.
4. If a camera shows `ENROLLED no`, run `face-unlock enroll --camera <path>`.

### IR LED does not flash (dark image in `sudo howdy test`)
Some laptops (including many ThinkPads, Dell XPS, and Surface models) need `linux-enable-ir-emitter` to trigger the IR LED.

**Version 7 or later** (`linux-enable-ir-emitter --version`). Version 7 has no boot service. face-unlock runs `linux-enable-ir-emitter run` as your user before each face scan, before `enroll`, before `camera test`, and in attention mode.

1. Connect the IR camera.
2. If you used version 6 before, run `linux-enable-ir-emitter migrate` as your user (not with sudo).
3. Else, run `linux-enable-ir-emitter configure` as your user.
4. Run `face-unlock camera test`.

> **Do not run `linux-enable-ir-emitter setup-howdy`.** It adds a PAM line before `pam_howdy` in every file in `/etc/pam.d/`, also inside the face-unlock block in `/etc/pam.d/sudo`. That block jumps by line counts, so an added line moves every jump. A refused scan can then jump onto `pam-gate pass`. face-unlock blocks that jump, because under sudo `pass` needs a one-time ticket that only Allow writes. `selftest` shows `FAIL sudo` until you repair the block. To repair, run `sudo linux-enable-ir-emitter setup-howdy --undo`, then `face-unlock pam sudo on`.

**Version 6:**

```bash
sudo linux-enable-ir-emitter configure -m -g
sudo systemctl enable --now linux-enable-ir-emitter.service
sudo howdy test
```

> If `sudo howdy test` already shows a clear, lit IR image without the emitter, your camera flashes IR automatically. `selftest` then shows `PASS IR emitter … not configured`.

### Face recognition is too strict or too loose
Adjust Howdy's SFace threshold (higher = stricter):

```bash
face-unlock sensitivity strict    # 0.75
face-unlock sensitivity balanced  # 0.6942 (default)
face-unlock sensitivity lenient   # 0.64
```

If lighting or glasses cause misses, run `face-unlock enroll` again while wearing glasses or in typical lighting — Howdy stores multiple embeddings per user.

---

## Lock screen issues

### Omarchy updated and the lock screen UI disappeared
Omarchy's post-update hook (`~/.config/omarchy/hooks/post-update.d/face-unlock.hook`) automatically rebuilds `boeycorp.lock` from the new upstream `omarchy.lock` + `lockscreen/face-unlock.patch`.

If the upstream lock screen changed in a way the patch doesn't match:
- `face-unlock` automatically falls back to stock `omarchy.lock` so **password unlock always works**.
- Check status or rebuild manually:

```bash
face-unlock lockscreen status
face-unlock lockscreen apply
omarchy restart shell
```

### Lock screen won't scan immediately after locking
That is the **grace period** (`grace_seconds`, default `4` seconds) preventing an accidental instant unlock when you press `Super + Ctrl + L`. Adjust it in **Unlock → Timing** or with `face-unlock config set grace_seconds 2`.

### Camera stopped scanning after a couple tries
- After `scan_attempts` misses (default `2`), the lock screen pauses the camera. Press **Enter** on an empty password field to trigger another scan.
- After `lockout_failures` misses (default `5`), a lockout activates for `lockout_seconds` (default `300`). Unlock with your password, or clear manually with `face-unlock lockout clear`.
- If you locked with `Super + Alt + L` (**Lockdown**), face unlock stays disabled until you unlock with your password.

---

## PAM & sudo recovery

### Emergency recovery if `sudo` PAM has a problem
1. Use an open root shell (`sudo -i`), or use `pkexec` (polkit does not read `/etc/pam.d/sudo`), or boot into recovery / switch to a TTY:
   ```bash
   face-unlock pam sudo off
   ```
2. Or restore the automatic backup directly:
   ```bash
   cp -a /etc/pam.d/sudo.face-unlock-backup /etc/pam.d/sudo
   ```
3. To disable all `face-unlock` PAM integration completely:
   ```bash
   face-unlock pam disable
   ```

### Sudo asks for a password instead of showing the banner
This is intentional fail-safe behavior whenever any of the following is true:
- Face for `sudo` is off (the default — enable with `face-unlock pam sudo on`).
- You are connected over **SSH** or **mosh** (`pam-gate prompt` refuses remote sessions).
- The laptop lid is closed, privacy mode (`enabled = false`) is on, lockdown is active, or a lockout is active.
- `omarchy-shell` is not running or has not loaded the `boeycorp.face-unlock` service yet (run `omarchy restart shell` and check `omarchy plugin list`).
- Your `/etc/pam.d/sudo` has an older 4-line block without the Allow step — run `face-unlock pam sudo on` to upgrade it in place.

### Testing PAM safely without locking yourself out
Install `pamtester` and test both stacks from a terminal:

```bash
# Test face lock stack
pamtester omarchy-lock-fingerprint "$(id -un)" authenticate

# Test sudo password fallback
pamtester sudo "$(id -un)" authenticate
```

---

## Plugin & bar widget issues

### Widget doesn't show on the bar
Verify the plugin validates and is enabled on the bar:

```bash
omarchy plugin validate ~/.config/omarchy/plugins/boeycorp.face-unlock
omarchy plugin list
omarchy bar put boeycorp.face-unlock --section right
omarchy restart shell
```

### Bar panel says "face-unlock is not installed"
If you installed the plugin from the Omarchy Plugin Store (`omarchy plugin add`), the shell widget is installed first, and the system backend (`face-unlock` CLI + PAM gate) still needs to be installed:
- Click the **Install** button in the panel's **Needs attention** card, or run:
  ```bash
  ~/.config/omarchy/plugins/boeycorp.face-unlock/install.sh
  ```

### Attention mode won't turn on
Attention mode requires `python-opencv`:

```bash
sudo pacman -S python-opencv
face-unlock attention on
```

Check its service logs if needed:

```bash
journalctl --user -u face-unlock-attention.service -n 50 --no-pager
```
