#!/usr/bin/env bash
# Remove face-unlock and give back the upstream lock screen.
set -euo pipefail
cd "$(dirname -- "$0")"
if command -v face-unlock >/dev/null; then
  face-unlock attention off >/dev/null 2>&1 || true
  face-unlock lockscreen remove || true
  face-unlock pam disable || true
fi
rm -f "$HOME/.config/omarchy/hooks/post-update.d/face-unlock.hook"
rm -f "${XDG_CONFIG_HOME:-$HOME/.config}/systemd/user/face-unlock-attention.service"
rm -rf "$HOME/.config/omarchy/plugins/boeycorp.face-unlock"
systemctl --user daemon-reload 2>/dev/null || true
sudo make uninstall PREFIX=/usr/local
echo "face-unlock removed. Your config and photos stay in ~/.config/face-unlock and ~/.local/state/face-unlock."
echo "Restart the shell: omarchy restart shell"
