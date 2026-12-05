#!/usr/bin/env bash
# Remove face-unlock and restore the upstream Omarchy lock screen and PAM stack.
# Usage: ./uninstall.sh [--purge] [--prefix <dir>]
set -euo pipefail

REPO_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)
cd "$REPO_DIR"

PREFIX="/usr/local"
PURGE=0

while (( $# > 0 )); do
  case "$1" in
    --purge)   PURGE=1; shift ;;
    --prefix)  PREFIX="${2:?--prefix requires a directory}"; shift 2 ;;
    -h|--help)
      cat <<'EOF'
Usage: ./uninstall.sh [--purge] [--prefix <dir>]

Removes face-unlock, restores the upstream Omarchy lock screen and PAM stack,
and removes the bar widget and systemd attention service.

Options:
  --purge          Also delete ~/.config/face-unlock and ~/.local/state/face-unlock
  --prefix <dir>   Prefix used during install (default: /usr/local)
EOF
      exit 0
      ;;
    *) printf 'uninstall.sh: unknown option: %s\n' "$1" >&2; exit 2 ;;
  esac
done

if command -v face-unlock >/dev/null; then
  face-unlock attention off >/dev/null 2>&1 || true
  # Remove the udev camera rule. Howdy goes back from /dev/v4l/by-id/face-unlock-ir to
  # the rank 1 IR camera (ir_device).
  if [[ -e /etc/udev/rules.d/70-face-unlock.rules ]]; then
    face-unlock camera priority rgb clear >/dev/null || true
    face-unlock camera priority ir clear >/dev/null || true
  fi
  face-unlock lockscreen remove || true
  face-unlock pam disable || true
fi

if command -v omarchy >/dev/null; then
  omarchy bar remove boeycorp.face-unlock >/dev/null 2>&1 || true
  omarchy plugin disable boeycorp.face-unlock >/dev/null 2>&1 || true
fi

rm -f "$HOME/.config/omarchy/hooks/post-update.d/face-unlock.hook"
rm -f "${XDG_CONFIG_HOME:-$HOME/.config}/systemd/user/face-unlock-attention.service"
systemctl --user daemon-reload 2>/dev/null || true

sudo make -s uninstall PREFIX="$PREFIX"
if [[ -e /etc/udev/rules.d/70-face-unlock.rules ]]; then
  sudo rm -f /etc/udev/rules.d/70-face-unlock.rules
  sudo udevadm control --reload || true
  echo "Removed the udev camera rule. If Howdy reads /dev/v4l/by-id/face-unlock-ir, set a camera:"
  echo "  sudo howdy set device_path /dev/v4l/by-path/<your-ir-camera>"
fi

if (( PURGE )); then
  rm -rf "$HOME/.config/face-unlock" "$HOME/.local/state/face-unlock"
  sudo rm -rf /etc/face-unlock
fi

# Remove the plugin folder last in case this script is running from inside it.
rm -rf "$HOME/.config/omarchy/plugins/boeycorp.face-unlock"

echo "face-unlock removed."
if (( ! PURGE )); then
  echo "Your config and snapshots remain in ~/.config/face-unlock and ~/.local/state/face-unlock (pass --purge to delete them)."
fi
if [[ -f "$HOME/.config/hypr/bindings.lua" ]] && grep -q 'face-unlock lock' "$HOME/.config/hypr/bindings.lua"; then
  echo "Note: remove the face-unlock lines from ~/.config/hypr/bindings.lua if you added them."
fi
echo "Restart the shell to apply: omarchy restart shell"
