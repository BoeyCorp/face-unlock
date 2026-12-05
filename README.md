<p align="center">
  <img src="assets/icon.svg" width="72" height="72" alt="Face Unlock icon">
</p>

<h1 align="center">Face Unlock for Omarchy</h1>

<p align="center">
  IR face unlock, unified bar settings panel, attention auto-lock, and an interactive Allow confirmation banner for <code>sudo</code> — built on Howdy and Omarchy's native Quickshell plugin system.
</p>

<p align="center">
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-blue.svg" alt="MIT License"></a>
  <a href="manifest.json"><img src="https://img.shields.io/badge/Omarchy_Plugin-v2.0.1-7aa2f7.svg" alt="Omarchy Plugin"></a>
  <a href="docs/THREAT-MODEL.md"><img src="https://img.shields.io/badge/security-threat_model-e0af68.svg" alt="Threat Model"></a>
</p>

<p align="center">
  <img src="preview.png" alt="Face Unlock overview panel, sudo confirmation banner, and lock screen UI" width="960">
</p>

> **Security note:** Face unlock is a convenience feature — it is not stronger than your password. Your password always works as a fallback, and PAM enforces every rule. Read [docs/THREAT-MODEL.md](docs/THREAT-MODEL.md) before enabling it (especially before opting into face for `sudo`).

---

## Features

| Feature | How it works |
|---|---|
| **Hands-free lock screen unlock** | Runs Howdy in the background PAM stack (`omarchy-lock-fingerprint`) while keeping the password field ready. Works on laptops with an IR camera (tested on Surface Laptop Studio; auto-detects any `GREY` V4L2 IR camera). |
| **Grace period** | Waits `grace_seconds` (default `4` s) after a manual lock before starting the first scan. |
| **Scan limit** | Stops scanning after `scan_attempts` misses (default `2`). Press **Enter** on an empty password field to scan again. |
| **Automatic lockout** | After `lockout_failures` failed scans (default `5`), disables face scans for `lockout_seconds` (default `300` s) with a live countdown. Password unlock still works. |
| **Lockdown (panic lock)** | `face-unlock lock --panic` (`Super + Alt + L`): forces password-only unlock until the next password unlock and clears cached `sudo` credentials. |
| **Lid check** | Refuses face scans whenever the laptop lid is closed. |
| **Face for `sudo` (opt-in)** | Off by default (`face-unlock pam sudo on`). A focused confirmation banner drops from the bar, dims the screen, spotlights the calling window, and unlocks **Allow** (`Enter`) only after a face match. **Deny** (`Esc`) or timeout (`sudo_confirm_seconds`, default `30` s) cancels `sudo`. Refuses SSH sessions and falls back to password if the banner is unavailable. |
| **Unified bar panel** | Single keyboard-driven Omarchy bar panel (`boeycorp.face-unlock`) with 5 tabs: **Overview**, **Unlock**, **Attention**, **Security**, and **System**. Follows your active Omarchy theme and language live. |
| **Camera priority** | With more than one IR or RGB camera, `face-unlock camera priority ir <path>...` sets a rank order. A udev rule gives Howdy the connected camera with the highest rank, and moves to the next rank when a camera goes away. Change the order with the up and down buttons in **System → Cameras**. |
| **5-pose guided enrollment** | `face-unlock enroll` guides you through 5 head poses (`centre`, `left`, `right`, `up`, `down`) using YuNet landmarks before saving each model. |
| **Attention mode (opt-in)** | Off by default. Uses a user systemd service to check for a face with a single IR frame every few seconds (never saving frames) and locks automatically when you walk away. |
| **Failed-attempt photos (opt-in)** | Off by default. Captures an RGB snapshot after repeated wrong passwords on the lock screen (stored in `~/.local/state/face-unlock/snapshots`, mode `700`, auto-pruned after `30` days). |
| **Model integrity pins & self-test** | `face-unlock models pin` / `models verify` check SHA-256 hashes of Howdy's detection models. `face-unlock selftest` audits the whole stack with PASS / WARN / FAIL. |

---

## Screenshots

### Bar Panel

Click the Face Unlock icon in the Omarchy bar (or press `1`–`5` once open) to switch between tabs:

| Overview | Unlock & Enrollment |
|---|---|
| <img src="docs/screenshots/overview.png" alt="Overview tab" width="410"> | <img src="docs/screenshots/unlock.png" alt="Unlock tab" width="410"> |

| Attention Mode | Security & Sudo |
|---|---|
| <img src="docs/screenshots/attention.png" alt="Attention tab" width="410"> | <img src="docs/screenshots/security.png" alt="Security tab" width="410"> |

<details>
<summary>More panel views (System tab & Lockout / Alert state)</summary>

| System & Diagnostics | Active Lockout & Alerts |
|---|---|
| <img src="docs/screenshots/system.png" alt="System tab" width="410"> | <img src="docs/screenshots/alert.png" alt="Alert and lockout state" width="410"> |

</details>

### Interactive `sudo` Confirmation Banner (Opt-in)

When `face-unlock pam sudo on` is enabled, `sudo` never runs root commands on a passive face match alone. The shell dims the desktop, highlights and links to the window that invoked `sudo`, scans your face, and enables **Allow** (`Enter`) only after a match:

<p align="center">
  <img src="docs/screenshots/sudo-stage.png" alt="Sudo confirmation banner linked to Ghostty terminal" width="880">
</p>

<details>
<summary>All sudo banner states (scanning, matched, rejected, timeout, unavailable, lockdown)</summary>

<p align="center">
  <img src="docs/screenshots/sudo.png" alt="All sudo banner states" width="760">
</p>

</details>

### Lock Screen States

The lock screen is built by patching upstream `omarchy.lock` (never forked) and automatically rebuilds after every Omarchy update:

| Scanning | Lockout |
|---|---|
| <img src="docs/screenshots/lockscreen-scanning.png" alt="Lock screen scanning state" width="440"> | <img src="docs/screenshots/lockscreen-lockout.png" alt="Lock screen lockout state" width="440"> |

---

## Install

### Option 1: Omarchy Plugin Store / CLI (Recommended)

Install and enable the shell plugin directly with Omarchy:

```bash
omarchy plugin add https://github.com/BoeyCorp/face-unlock --enable
```

Then either click the **Face Unlock** icon in your bar and press **Install**, or run the bundled interactive installer directly:

```bash
~/.config/omarchy/plugins/boeycorp.face-unlock/install.sh
```

### Option 2: Single-script install from Git

```bash
git clone https://github.com/BoeyCorp/face-unlock.git
cd face-unlock
./install.sh
```

The interactive `./install.sh` script is idempotent and asks for confirmation before every step:
1. Checks and offers to install missing Arch / AUR dependencies.
2. Downloads Howdy detection models (if missing) and auto-detects your IR (`GREY`) and RGB cameras under `/dev/v4l/by-path/`.
3. Optionally configures `linux-enable-ir-emitter` if your IR LED does not flash automatically.
4. Installs `face-unlock` to `/usr/local` and runs `face-unlock setup` (config, patched lock screen, post-update hook, attention unit, and bar widget).
5. Enables `/etc/pam.d/face-unlock` for the lock screen (leaving `omarchy-lock-password` untouched; face for `sudo` stays off by default).
6. Offers to run 5-pose enrollment (`face-unlock enroll`) and pin model SHA-256 hashes (`face-unlock models pin`).
7. Places `boeycorp.face-unlock` on the right section of the bar, restarts `omarchy-shell`, optionally appends Hyprland lock/lockdown bindings (with backup), and runs `face-unlock selftest`.

Pass `./install.sh --help` to see non-interactive and skip flags (`--yes`, `--skip-packages`, `--skip-camera`, `--skip-enroll`, `--skip-bindings`, `--skip-restart`, `--prefix <dir>`).

### Option 3: Arch PKGBUILD

```bash
git clone https://github.com/BoeyCorp/face-unlock.git
cd face-unlock/packaging
makepkg -si
face-unlock setup
face-unlock pam enable
face-unlock enroll
face-unlock models pin
omarchy bar put boeycorp.face-unlock --section right
omarchy restart shell
```

---

## External Dependencies

All dependencies are standard Arch Linux or AUR packages. `./install.sh` checks for them and offers to install anything missing:

| Package | Source | Required? | Purpose |
|---|---|---|---|
| `howdy-next` | AUR | **Required** | IR face recognition PAM module (`pam_howdy.so`) & SFace/YuNet models |
| `jq` | Arch (`extra`) | **Required** | JSON status, config, and `shell.json` updates |
| `v4l-utils` | Arch (`extra`) | **Required** | Camera discovery and format inspection (`v4l2-ctl`) |
| `patch` | Arch (`core`) | **Required** | Applies `lockscreen/face-unlock.patch` onto upstream `omarchy.lock` |
| `linux-enable-ir-emitter` | AUR | Optional | Triggers IR emitter LED on laptops whose camera doesn't flash IR automatically |
| `python-opencv` | Arch (`extra`) | Optional | 5-pose enrollment guide (`posecheck.py`) and attention mode (`attention.py`) |
| `ffmpeg` | Arch (`extra`) | Optional | Captures RGB photos on repeated failed password attempts (opt-in) |
| `pamtester` | AUR | Optional | Safe terminal testing of PAM stacks without locking |

---

## Settings & Shortcuts

Everything is available in the bar panel (**Face Unlock** icon) or via `face-unlock settings`:

| Tab | What it controls |
|---|---|
| **Overview** | Live status, actionable alerts, lockout meter, Face unlock & Attention switches, inline self-test health chips, quick actions |
| **Unlock** | Privacy mode, grace period, scans per wake, recognition strictness (`sface_threshold`), 5-pose enrollment & profiles, sounds, lock screen preview |
| **Attention** | Attention mode (off by default), away timeout, check interval, battery behavior, safety rules |
| **Security** | Lockout thresholds, lockdown (`Super + Alt + L`), failed-attempt photos (off by default), face for `sudo` (off by default) |
| **System** | IR & RGB camera picker, IR emitter status, PAM stack status, lock screen patch status, model SHA-256 pins, config file |

- **Left click** bar icon: opens **Overview**. **Right click**: opens **Unlock**.
- **Panel keys**: `1`–`5` switch tabs · `r` refresh & re-run self-test · `↑`/`↓` or `j`/`k` scroll · `Esc` or `q` close.
- **Sudo banner keys**: `Enter` Allow (after face match) · `Esc` Deny.
- **Hyprland bindings** (optional, offered by `./install.sh`): `Super + Ctrl + L` locks normally; `Super + Alt + L` activates password-only lockdown.

---

## Design Rules

1. **PAM makes every decision.** `lib/pam-gate` checks lockdown, lockout, lid state, privacy mode, and sudo confirmation before Howdy runs or grants access. The QML UI only reflects state; restarting the shell cannot weaken a rule.
2. **One PAM include, untouched password stack.** All face rules live in `/etc/pam.d/face-unlock`. `/etc/pam.d/omarchy-lock-password` never changes.
3. **A patch, not a fork.** The lock screen is upstream `omarchy.lock` + `lockscreen/face-unlock.patch`, rebuilt automatically by an Omarchy `post-update.d` hook. If upstream diverges and the patch fails, stock `omarchy.lock` stays in use.
4. **No PATH shims.** No fake `fprintd-list` and no wrapped `omarchy-system-lock`.
5. **Fail safe.** If the camera, Howdy, IR emitter, or shell banner fails, password authentication always works.

---

## Documentation

| Guide | Contents |
|---|---|
| [docs/CONFIGURATION.md](docs/CONFIGURATION.md) | Every config key, type, range, default, camera path discovery, strictness tuning, and Hyprland bindings |
| [docs/CLI.md](docs/CLI.md) | Full reference for every `face-unlock` command, flag, and `omarchy-shell` IPC endpoint |
| [docs/DESIGN.md](docs/DESIGN.md) | Architecture, lock screen & sudo PAM flows, banner IPC protocol, and plugin distribution layouts |
| [docs/THREAT-MODEL.md](docs/THREAT-MODEL.md) | Security boundaries, what face unlock protects against, and what it does **not** protect against |
| [docs/TROUBLESHOOTING.md](docs/TROUBLESHOOTING.md) | Camera & IR emitter debugging, lock screen rebuilds, PAM/sudo recovery, and attention mode logs |
| [docs/PUBLISHING.md](docs/PUBLISHING.md) | Checklist and submission template for the Omarchy Plugin Marketplace |

---

## Testing & Development

```bash
# Run the full test suite (config parser, PAM jump walk, gate modes, patch, QML safety, i18n, shellcheck, python)
make test

# Validate the Omarchy plugin manifest and structure
omarchy plugin validate .

# Render the bar widget on a live theme strip and report any QML warnings
omarchy agent look plugin .

# Compile the patched lock screen QML without installing it
tests/compile-lock.sh

# Render all bar panel tabs and sudo banner views with mock data (requires active Omarchy session)
tests/render-ui.sh

# Preview any lock screen face state or the sudo confirmation banner safely
face-unlock preview scanning   # waiting, scanning, ready, matched, rejected, paused, lockout, lockdown
face-unlock preview sudo       # interactive sample of the sudo Allow banner (no command runs)
```

---

## Uninstall

To cleanly remove `face-unlock`, restore the upstream Omarchy lock screen, and restore PAM stacks:

```bash
# If installed via Omarchy Plugin Store / CLI:
~/.config/omarchy/plugins/boeycorp.face-unlock/uninstall.sh

# Or from a local git clone:
./uninstall.sh
```

Pass `--purge` to also delete `~/.config/face-unlock`, `~/.local/state/face-unlock`, and `/etc/face-unlock`:

```bash
./uninstall.sh --purge
```

If you only installed the shell plugin without running `./install.sh`, remove it with:

```bash
omarchy plugin remove boeycorp.face-unlock
```

Finally, restart the shell:

```bash
omarchy restart shell
```

---

## License

[MIT License](LICENSE) © 2026 BoeyCorp
