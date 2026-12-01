#!/usr/bin/env bash
# Compile the patched lock plugin (Service.qml, LockView.qml) without
# creating it: a created Service could take a real session lock.
# Needs Quickshell (qs) and an Omarchy shell under $OMARCHY_PATH.
set -euo pipefail
cd "$(dirname -- "$0")/.."
shell=${OMARCHY_PATH:-/usr/share/omarchy}/shell
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
ln -s "$shell/Commons" "$work/Commons"
ln -s "$shell/Ui" "$work/Ui"
ln -s "$shell/services" "$work/services"
cp -a "$shell/plugins/lock" "$work/lock"
patch -s -p1 -d "$work/lock" <lockscreen/face-unlock.patch
cp -r lockscreen/i18n "$work/lock/"
cat >"$work/shell.qml" <<'QML'
import QtQuick
import Quickshell
import "lock"
ShellRoot {
  Component { id: service; Service {} }
  Component { id: view; LockView {} }
}
QML
log=$(timeout 8 qs -p "$work" 2>&1 || true)
if grep -qE "ERROR|unavailable|Expected token" <<<"$log"; then
  grep -E "ERROR|caused by" <<<"$log"
  exit 1
fi
echo "ok    lock plugin compiles"
