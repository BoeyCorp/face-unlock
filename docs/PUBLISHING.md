# Publishing to the Omarchy Plugin Store

This repository is prepared for submission to the official [Omarchy Plugin Marketplace](https://omarchyplugins.com/) ([`omacom/omarchy-plugin-marketplace`](https://github.com/omacom/omarchy-plugin-marketplace)).

## Pre-submission checklist

- [x] **Root `manifest.json`** — single manifest at repository root (`id`: `boeycorp.face-unlock`, `schemaVersion`: `1`, `kinds`: `["bar-widget", "service"]`, safe relative `entryPoints`, `license`: `"MIT"`).
- [x] **Root `LICENSE`** — MIT License at repository root.
- [x] **Root `README.md`** — documents features, screenshots, external dependencies, license, installation, and removal.
- [x] **Root `preview.png`** — optimized preview image for marketplace cards and detail pages.
- [x] **No symlinks** anywhere in the repository (`omarchy plugin validate .` passes).
- [x] **Omarchy Quattro QML compatibility** — uses `Commons.Color.*` (no unqualified `Color.*`), `PlainText` (`Text.PlainText`) everywhere, vertical bar awareness (`root.vertical` / `root.barSize`), no restricted auth service lookups, no second Quickshell process.
- [x] **Automated Security Baseline clean** — no download-and-execute shell pipes, no unpinned remote Git execution, no passwordless sudoers rules, and no shared `/tmp` PID files (all runtime state is in `$XDG_RUNTIME_DIR/face-unlock` mode `700`).
- [x] **Explicit user consent** — `./install.sh` asks before installing packages, configuring cameras, enabling PAM, or appending Hyprland keybindings.

## Local verification before submitting

Run these checks on the exact commit you plan to publish on `master`:

```bash
# 1. Validate plugin manifest and structure
omarchy plugin validate .

# 2. Render bar widget and check for QML warnings/errors
omarchy agent look plugin .

# 3. Run the full test suite (PAM gate, config parser, patch, QML safety, i18n, shellcheck, python)
make test

# 4. Verify the patched lock screen QML compiles cleanly
tests/compile-lock.sh
```

## Submitting to `omacom/omarchy-plugin-marketplace`

1. Merge and push your changes to `https://github.com/BoeyCorp/face-unlock` (`master`) and ensure the repository is **public**.
2. Create the submission issue body (following [`omacom/omarchy-plugin-marketplace/SUBMISSION.md`](https://github.com/omacom/omarchy-plugin-marketplace/blob/main/SUBMISSION.md)):

```bash
cat > /tmp/omarchy-plugin-submission.md <<'EOF'
### Repository URL

https://github.com/BoeyCorp/face-unlock

### Category

System

### Tags

security, bar, quickshell

### Suggest a missing tag

_No response_

### Maintainer notes

Face Unlock pairs an Omarchy bar widget + unified settings panel (`BarWidget.qml`) and an interactive Allow/Deny sudo confirmation banner (`SudoPrompt.qml`) with a local CLI/PAM backend (`face-unlock`, Howdy). Installing the plugin from the marketplace loads the bar widget immediately; clicking Install in the panel runs the repository's interactive `./install.sh` to set up system dependencies (`howdy-next`, `v4l-utils`, `jq`, `patch`, optional `linux-enable-ir-emitter`, `python-opencv`, `ffmpeg`), PAM lock screen integration, and optional Hyprland keybindings with explicit user confirmation at every step. Face for `sudo` is off by default.

### Submission checklist

- [x] The repository is public and contains installation and removal instructions.
- [x] I have documented the plugin license and any external dependencies.
- [x] I confirm that I own or have permission to submit this plugin and its preview assets.
- [x] The plugin does not overwrite user configuration without explicit consent.
- [x] I understand that approval is for listing and is not a security review.
EOF
```

3. Review the file and open the submission issue with `gh`:

```bash
gh issue create \
  --repo omacom/omarchy-plugin-marketplace \
  --title "[Plugin]: Face Unlock" \
  --body-file /tmp/omarchy-plugin-submission.md
```

### Expected automated baseline capabilities

Because `face-unlock` includes an installer script (`install.sh`), interacts with `pacman`/`yay`, documents `git clone` of this repository, configures PAM (`sudo`), and ships a user systemd unit (`face-unlock-attention.service`), the marketplace's Automated Security Baseline will report informational review capabilities (`installer`, `package-manager`, `privilege`, `remote-build`, `service-management`) with **zero blocking findings**. A marketplace maintainer reviews those documented capabilities before applying `approved-and-verified`.
