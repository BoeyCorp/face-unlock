#!/usr/bin/env bash
# Render the real bar card and settings window QML with mock data, in a
# standalone Quickshell window. Needs a running Omarchy (Hyprland) session.
# Usage: tests/render-ui.sh [out-dir]
set -euo pipefail
cd "$(dirname -- "$0")/.."
out=$(realpath -m "${1:-mockups/qml}")
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
shell=${OMARCHY_PATH:-/usr/share/omarchy}/shell
ln -s "$shell/Commons" "$work/Commons"
ln -s "$shell/Ui" "$work/Ui"
ln -s "$shell/services" "$work/services"
cp -r plugin/boeycorp.face-unlock "$work/plugin"
cp tests/qml-harness/shell.qml "$work/shell.qml"
cp tests/qml-harness/Harness.qml tests/qml-harness/SudoHarness.qml tests/qml-harness/SudoStageHarness.qml "$work/plugin/"
cp tests/qml-harness/Mock.qml "$work/plugin/components/Mock.qml"
mkdir -p "$out"
status=0
for view in overview alert unlock attention security system sudo sudo-stage; do
  case $view in sudo) size=800x1000 ;; sudo-stage) size=1280x800 ;; *) size=520x1300 ;; esac
  log=$(omarchy agent look app --size "$size" --after 3 --out "$out/$view.png" -- \
    env FU_VIEW="$view" qs -p "$work" 2>&1) || status=1
  if grep -v "qt.qpa.services" <<<"$log" | grep -qiE "(error|unavailable|TypeError|ReferenceError)"; then
    echo "== $view"; grep -v "qt.qpa.services" <<<"$log" | grep -iE "error|unavailable|warn" | head -20; status=1
  else
    echo "ok    $view -> $out/$view.png"
  fi
done
exit $status
