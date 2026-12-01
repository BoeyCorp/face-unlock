#!/usr/bin/env bash
# Install face-unlock: system files with sudo, then the user parts.
# Safe to run again: each step replaces its own files only.
set -euo pipefail
cd "$(dirname -- "$0")"

missing=()
for pkg in howdy-next linux-enable-ir-emitter; do
  pacman -Q "$pkg" >/dev/null 2>&1 || missing+=("$pkg")
done
for pkg in jq ffmpeg v4l-utils python-opencv; do
  pacman -Q "$pkg" >/dev/null 2>&1 || missing+=("$pkg")
done
if (( ${#missing[@]} )); then
  echo "Missing packages: ${missing[*]}"
  echo "Install them first, for example: yay -S ${missing[*]}"
  exit 1
fi

sudo make install PREFIX=/usr/local
face-unlock setup

# Remove the parts of the old build that this version replaces.
for old in "$HOME/.local/bin/fprintd-list" "$HOME/.local/bin/omarchy-system-lock"; do
  if [[ -e $old ]]; then
    mv -- "$old" "$old.face-unlock-old"
    echo "Moved the old $old out of PATH (kept as $old.face-unlock-old)."
  fi
done
if [[ -e /usr/local/bin/omarchy-face-unlock-delay ]]; then
  echo "Old PAM delay script found. Remove it after 'face-unlock pam enable':"
  echo "  sudo rm /usr/local/bin/omarchy-face-unlock-delay"
fi
