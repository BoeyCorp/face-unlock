#!/usr/bin/env bash
# face-unlock tests. Run: tests/run.sh
# Uses the real runtime directory of the current user, and restores it after.
# shellcheck disable=SC2015,SC2016  # ok/bad always return 0; literal $() is test data
set -uo pipefail
cd "$(dirname -- "$0")/.." || exit 1
pass=0 fail=0
ok()   { pass=$((pass + 1)); printf 'ok    %s\n' "$1"; }
bad()  { fail=$((fail + 1)); printf 'FAIL  %s\n' "$1"; }
expect() { # expect <exit-code> <name> <command...>
  local want=$1 name=$2; shift 2
  "$@" >/dev/null 2>&1; local got=$?
  [[ $got == "$want" ]] && ok "$name" || bad "$name (exit $got, want $want)"
}

# ---- config parser
source lib/common.sh
tmp=$(mktemp -d)
cat >"$tmp/config" <<'CFG'
grace_seconds = 7
scan_attempts = 99          # out of range: ignored
lockout_failures = abc      # wrong type: ignored
enabled = false
ir_device = /dev/../etc/shadow
rgb_device = /dev/video0
$(rm -rf /) = true
unknown_key = 1
CFG
fu_load_config "$tmp/config"
[[ ${FU_CONFIG[grace_seconds]} == 7 ]] && ok "config: valid int" || bad "config: valid int"
[[ ${FU_CONFIG[scan_attempts]} == 2 ]] && ok "config: out of range ignored" || bad "config: out of range"
[[ ${FU_CONFIG[lockout_failures]} == 5 ]] && ok "config: bad type ignored" || bad "config: bad type"
[[ ${FU_CONFIG[enabled]} == false ]] && ok "config: bool" || bad "config: bool"
[[ ${FU_CONFIG[ir_device]} == "${FU_DEFAULTS[ir_device]}" ]] && ok "config: path traversal ignored" || bad "config: path traversal"
[[ ${FU_CONFIG[rgb_device]} == /dev/video0 ]] && ok "config: valid path" || bad "config: valid path"
ln -s "$tmp/config" "$tmp/link"
fu_load_config "$tmp/link"
[[ ${FU_CONFIG[grace_seconds]} == 4 ]] && ok "config: symlink refused" || bad "config: symlink refused"
printf 'enabled = false' >"$tmp/nonl"
fu_load_config "$tmp/nonl"
[[ ${FU_CONFIG[enabled]} == false ]] && ok "config: last line without newline" || bad "config: last line without newline"
{ printf 'grace_seconds = 9   # %s\n' "$(printf 'x%.0s' {1..300})"; printf 'enabled = false\n'; } >"$tmp/long"
fu_load_config "$tmp/long"
[[ ${FU_CONFIG[enabled]} == false && ${FU_CONFIG[grace_seconds]} == 9 ]] && ok "config: long line does not split" || bad "config: long line (grace=${FU_CONFIG[grace_seconds]})"
rm -rf "$tmp"

# ---- PAM files: control flags
pamf=share/pam/face-unlock
howdy_line=$(grep -E '^auth.*pam_howdy' "$pamf")
[[ $howdy_line == *auth_err=bad* && $howdy_line == *maxtries=bad* && $howdy_line == *ignore=2* && $howdy_line == *default=die* ]] \
  && ok "pam: only a real Howdy miss is counted; PAM_IGNORE skips fail and pass" || bad "pam: howdy flags: $howdy_line"
sudo_howdy=$(grep -E '^auth.*pam_howdy' share/pam/sudo-snippet)
[[ $sudo_howdy == *success=2* && $sudo_howdy == *auth_err=ignore* && $sudo_howdy == *" ignore=1"* && $sudo_howdy == *default=1* ]] \
  && ok "pam: sudo snippet sends a match to confirm, errors to abort" || bad "pam: sudo howdy flags: $sudo_howdy"
grep -q 'args.pose in ("left", "right") and args.opposite_of' lib/posecheck.py \
  && ok "pose: opposite-of applies to left/right only" || bad "pose: opposite-of guard"
head -1 lib/pam-gate | grep -q -- '-p' && ok "gate: bash -p shebang" || bad "gate: shebang"
[[ $(grep -c 'pam_exec.so' "$pamf") == $(grep 'pam_exec.so' "$pamf" | grep -c 'ignore=ignore') ]] \
  && ok "pam: pam_exec lines ignore PAM_IGNORE (setcred)" || bad "pam: pam_exec lines need ignore=ignore"
! grep -rqE '\][[:space:]]+substack' share/pam bin && ok "pam: no [..] substack lines" || bad "pam: [..] substack is invalid"
snip=share/pam/sudo-snippet
mapfile -t rules < <(grep -E '^auth' "$snip")
# Walk every auth result (success, a miss, a Howdy auth_err) of every line.
# Only Allow (confirm, success) may reach "pass"; every miss must leave the
# block, so the password lines run.
names=(check prompt howdy fail abort confirm pass)
jump_ok=1
for i in "${!rules[@]}"; do
  [[ ${rules[$i]} == *"pam-gate ${names[$i]}"* || ( ${names[$i]} == howdy && ${rules[$i]} == *pam_howdy* ) ]] || jump_ok=0
  ctl=${rules[$i]#*[}; ctl=${ctl%%]*}
  for result in success default auth_err; do
    action=$(grep -oE "(^| )$result=[a-z0-9]+" <<<" $ctl" | head -n1 | cut -d= -f2)
    [[ -z $action ]] && action=$(grep -oE "(^| )default=[a-z0-9]+" <<<" $ctl" | cut -d= -f2)
    case $action in
      ignore) next=$((i + 1)) ;;
      done|die|ok|bad) next=99 ;;
      *) next=$((i + 1 + action)) ;;
    esac
    if (( next == 6 )) && ! [[ ${names[$i]} == confirm && $result == success ]]; then jump_ok=0; echo "  ${names[$i]} $result -> pass"; fi
    if [[ $result == default ]] && (( i < 6 && next <= 6 )) && [[ ${names[$i]} != howdy ]]; then
      # A miss of a gate line leaves the block, except fail/abort, which skip to its end too.
      jump_ok=0; echo "  ${names[$i]} miss -> ${names[$next]}"
    fi
  done
done
[[ ${#rules[@]} == 7 && $jump_ok == 1 && ${rules[6]} == *success=done* ]] \
  && ok "pam: sudo snippet reaches pass only by Allow; every miss leaves the block" || bad "pam: sudo snippet jumps"
grep -q 'setpriv' lib/pam-gate && ok "gate: drops root with setpriv" || bad "gate: no root drop"
# An added line (as linux-enable-ir-emitter setup-howdy writes before
# pam_howdy) moves the jumps: a check miss then lands on pass. So pass under
# sudo needs the root-only ticket that confirm writes after Allow.
moved=$(( 1 + $(grep -m1 -E '^auth' "$snip" | grep -oE 'default=[0-9]+' | cut -d= -f2) ))
[[ $moved == 7 ]] && ok "pam: an added line inside the sudo block moves a check miss onto pass (why the ticket exists)" \
  || bad "pam: jump count changed ($moved)"
gate_root=$(sed -n '/^if (( EUID == 0 )); then/,/^fi/p' lib/pam-gate)
grep -q 'ticket_take "$PPID" || exit 1' <<<"$gate_root" && grep -q 'ticket_write "$sudo_pid" || exit 1' <<<"$gate_root" \
  && ok "gate: sudo pass needs the root-only Allow ticket" || bad "gate: no Allow ticket for sudo pass"
grep -q 'TICKET_DIR=/run/face-unlock-allow' lib/pam-gate && grep -q '"0 700"' lib/pam-gate \
  && ok "gate: ticket directory is root-owned, mode 700" || bad "gate: ticket directory"
sed -n '/^  check)/,/;;/p' lib/pam-gate | tail -n 4 | grep -q 'fu_emitter_run "$home"' \
  && ok "gate: IR emitter runs only after every gate check passes" || bad "gate: emitter run position"
grep -q '^FU_EMITTER=/usr/bin/linux-enable-ir-emitter$' lib/common.sh \
  && ok "emitter: fixed path, not from the environment" || bad "emitter: path"
grep -q 'mv -fT' lib/common.sh && ok "state: mv -T never follows a symlinked dir" || bad "state: mv without -T"

# ---- status: an empty attention.json gives present=null, not a crash
fake_rt=$(fu_runtime_dir "$(id -u)")
if [[ -d $fake_rt ]]; then
  had_att=0; [[ -f $fake_rt/attention.json ]] && { had_att=1; cp -a "$fake_rt/attention.json" "$fake_rt/attention.json.bak"; }
  : >"$fake_rt/attention.json"
  [[ $(bin/face-unlock status --json 2>/dev/null | jq -c .present) == null ]] && ok "status: empty attention.json is safe" || bad "status: empty attention.json"
  rm -f "$fake_rt/attention.json"
  (( had_att )) && mv "$fake_rt/attention.json.bak" "$fake_rt/attention.json"
fi

# ---- round 3 regressions
out=$(bin/face-unlock config set 2>&1); [[ $out == *"unknown key"* ]] && ok "config: empty key is refused cleanly" || bad "config: empty key: $out"
grep -q 'sudo mv -fT -- "$stage" "$dest"' bin/face-unlock && ! grep -qE 'sudo install -m 644 [^|]*"\$PAM_DIR/' bin/face-unlock \
  && ok "pam: root files are replaced by rename" || bad "pam: a direct sudo install to /etc/pam.d remains"
bin/face-unlock status --json | jq -e 'has("lockscreenMatches")' >/dev/null && ok "status: short status has lockscreenMatches" || bad "status: lockscreenMatches"
grep -q 'ENVIRON\["SNIP"\]' bin/face-unlock && ok "pam: sudo snippet passed via ENVIRON" || bad "pam: awk -v"
grep -q 'time.monotonic() - last_seen' lib/attention.py && ok "attention: away time is monotonic" || bad "attention: wall clock"

# ---- install: only the two path lines change; templates still get filled
stage=$(mktemp -d)
if make -s install DESTDIR="$stage" PREFIX=/usr >/dev/null 2>&1; then
  inst=$stage/usr/bin/face-unlock
  changed=$(diff <(sed -n '1,400p' bin/face-unlock) <(sed -n '1,400p' "$inst") | grep -c '^>' || true)
  [[ $changed == 2 ]] && grep -q '^LIBDIR="/usr/lib/face-unlock"$' "$inst" && grep -q 's|@LIBDIR@|' "$inst" \
    && ok "install: placeholders kept for the templates" || bad "install: $changed changed lines"
  rendered=$(sed "s|@LIBDIR@|/usr/lib/face-unlock|g" share/pam/face-unlock)
  ! grep -q '@LIBDIR@' <<<"$rendered" && ok "install: PAM template renders" || bad "install: PAM template"
else
  bad "install: make install into a stage dir failed"
fi
rm -rf "$stage"

# ---- jq: present=false survives
[[ $(echo '{"present":false}' | jq -c 'if .present == null then null else .present end') == false ]] \
  && ok "status: present=false is kept" || bad "status: present=false"

# ---- PAM gate
PAM_USER=$(id -un); export PAM_USER
gate=lib/pam-gate
rundir=$(fu_runtime_dir "$(id -u)")
backup=$(mktemp -d)
[[ -d $rundir ]] && cp -a "$rundir/." "$backup/"
rm -f "$rundir/state" "$rundir/lockdown"
cfg_home=$(getent passwd "$PAM_USER" | cut -d: -f6)/.config/face-unlock/config
limit=5
if [[ -f $cfg_home ]]; then fu_load_config "$cfg_home"; limit=${FU_CONFIG[lockout_failures]}; fi

if command -v omarchy-hw-laptop-closed >/dev/null && omarchy-hw-laptop-closed; then
  echo "skip  PAM gate: the lid is closed"
else
  expect 0 "gate: check allows a scan" "$gate" check
  for ((i = 1; i < limit; i++)); do expect 1 "gate: fail $i returns failure" "$gate" fail; done
  expect 0 "gate: check still allows below the limit" "$gate" check
  expect 1 "gate: fail $limit starts lockout" "$gate" fail
  expect 1 "gate: check refuses during lockout" "$gate" check
  [[ $(stat -c %a "$rundir/state") == 600 ]] && ok "gate: state file mode 600" || bad "gate: state mode"
  rm -f "$rundir/state"
  expect 0 "gate: check allows after lockout cleared" "$gate" check
  : >"$rundir/lockdown"
  expect 1 "gate: check refuses in lockdown" "$gate" check
  rm -f "$rundir/lockdown"
  "$gate" fail; "$gate" fail
  expect 0 "gate: pass returns success" "$gate" pass
  [[ $(fu_read_kv "$rundir/state" failures) == 0 ]] && ok "gate: pass clears failures" || bad "gate: pass clears"
  expect 1 "gate: unknown mode refused" "$gate" whatever
  # sudo banner modes: never a success without a banner and an Allow.
  PAM_SERVICE=login expect 1 "gate: prompt refused outside sudo" "$gate" prompt
  PAM_SERVICE=sudo expect 1 "gate: prompt refused without sudo facts" "$gate" prompt
  PAM_SERVICE=login expect 1 "gate: confirm refused outside sudo" "$gate" confirm
  mkdir -p "$rundir/sudo"; chmod 700 "$rundir/sudo"
  rm -f "$rundir/sudo/current" "$rundir/sudo/answer"
  PAM_SERVICE=sudo expect 1 "gate: confirm refused without a request" "$gate" confirm
  printf 'id=77\npid=1\n' >"$rundir/sudo/current"
  printf 'id=77\nanswer=2\n' >"$rundir/sudo/answer"
  PAM_SERVICE=sudo expect 3 "gate: Deny during the scan denies" "$gate" confirm
  printf 'id=78\npid=1\n' >"$rundir/sudo/current"
  printf 'id=78\nanswer=1\n' >"$rundir/sudo/answer"
  PAM_SERVICE=sudo expect 1 "gate: confirm without a banner refuses, even with an Allow file" "$gate" confirm
  [[ ! -e $rundir/sudo/current ]] && ok "gate: confirm clears the request" || bad "gate: confirm left the request"
  PAM_SERVICE=sudo expect 1 "gate: abort returns failure" "$gate" abort
  PAM_USER='root;id' expect 1 "gate: bad user name refused" "$gate" check
  PAM_USER='' expect 1 "gate: empty user refused" "$gate" check
  # Lockout state that is not a number is read as 0, never as a shell value.
  printf 'failures=0\nlockout_until=$(touch /tmp/fu-pwn)\n' >"$rundir/state"
  expect 0 "gate: junk state ignored" "$gate" check
  [[ ! -e /tmp/fu-pwn ]] && ok "gate: junk state not executed" || bad "gate: junk executed"
fi
rm -f "$rundir/state" "$rundir/lockdown"
rm -rf "$rundir/sudo"
cp -a "$backup/." "$rundir/" 2>/dev/null || true
rm -rf "$backup"

# ---- lock screen patch
up=${OMARCHY_PATH:-/usr/share/omarchy}/shell/plugins/lock
if [[ -d $up ]]; then
  t=$(mktemp -d); cp -a "$up/." "$t/"
  expect 0 "patch: applies to the installed Omarchy lock plugin" patch -s -p1 -d "$t" --dry-run -i "$PWD/lockscreen/face-unlock.patch"
  rm -rf "$t"
fi

# ---- plugin text safety: no raw Text in the plugin; PlainText.qml is the one
# place that uses Text, and it sets Text.PlainText.
raw=$(grep -rlE '^\s*Text \{' plugin --include=*.qml | grep -v 'components/PlainText.qml' || true)
[[ -z $raw ]] && ok "qml: plugin uses PlainText only" || bad "qml: raw Text in: $raw"
grep -q 'textFormat: Text.PlainText' plugin/boeycorp.face-unlock/components/PlainText.qml \
  && ok "qml: PlainText sets Text.PlainText" || bad "qml: PlainText format"
added_texts=$(grep -c '^+\s*Text {' lockscreen/face-unlock.patch); added_plain=$(grep -c '^+\s*textFormat: Text.PlainText' lockscreen/face-unlock.patch)
[[ $added_texts == "$added_plain" ]] && ok "qml: all added Text in the patch is PlainText" || bad "qml: patch Text $added_texts vs PlainText $added_plain"
# Property names that start with "on" + capital are read as signal handlers.
bad_props=$(grep -rnE 'property [a-z]+ on[A-Z]' plugin --include=*.qml || true)
[[ -z $bad_props ]] && ok "qml: no on* property names" || bad "qml: on* property: $bad_props"
# Every string key the plugin uses exists in en.json.
missing=""
while IFS= read -r key; do
  jq -e --arg k "$key" 'has($k)' plugin/boeycorp.face-unlock/i18n/en.json >/dev/null || missing+=" $key"
done < <(grep -ohE 'strings\.tn?\("[a-zA-Z.]+[a-zA-Z]"' plugin -r --include=*.qml | sed -E 's/strings\.tn?\("//; s/"$//' | sort -u)
[[ -z $missing ]] && ok "i18n: every key exists" || bad "i18n: missing:$missing"

# ---- plugin path hardening & sudo preview safety
! grep -qE '(\[|execDetached\(\[)"face-unlock"' plugin/boeycorp.face-unlock/components/FaceUnlockService.qml \
  && ok "qml: FaceUnlockService uses absolute verified CLI path" || bad "qml: bare face-unlock in FaceUnlockService"
grep -q 'if (previewMode) { hide(); return }' plugin/boeycorp.face-unlock/SudoPrompt.qml \
  && ok "qml: sudo preview never writes answer or signals PID" || bad "qml: sudo preview guard missing"
grep -q 'boeycorp.face-unlock.sudo preview' bin/face-unlock \
  && ok "cli: preview sudo IPC wired" || bad "cli: preview sudo missing"

# ---- plugin manifest (Omarchy Plugin Store & omarchy plugin add)
[[ -f manifest.json ]] && ok "manifest: root manifest.json exists" || bad "manifest: missing root manifest.json"
[[ ! -e plugin/boeycorp.face-unlock/manifest.json ]] && ok "manifest: single root manifest only" || bad "manifest: duplicate nested manifest"
if command -v omarchy >/dev/null; then
  expect 0 "manifest: omarchy plugin validate ." omarchy plugin validate .
fi

# ---- camera priority: parser, udev rule, link choice
source lib/common.sh
fu_load_config /nonexistent
bp=/dev/v4l/by-path
c1=$bp/pci-0000:00:99.0-usb-0:1:1.2-video-index0
c2=$bp/pci-0000:00:99.0-usb-0:7.1:1.2-video-index0
fu_validate ir_priority none && ok "priority: none" || bad "priority: none"
fu_validate ir_priority "$c1,$c2" && ok "priority: two cameras" || bad "priority: two cameras"
for v in "$c1,$c1" "$c1," ",$c1" "$c1,,$c2" "$bp/../x-video-index0" "$bp/pci-0000:00:99.0-usbv2-0:1:1.2-video-index0" \
         "$bp/pci-*-video-index0" "/dev/video0" "$c1,$bp/a-video-index0,$bp/b-video-index0,$bp/c-video-index0,$bp/d-video-index0" ""; do
  fu_validate ir_priority "$v" && bad "priority: refuses '$v'" || ok "priority: refuses '${v:0:40}'"
done
FU_CONFIG[ir_priority]="$c1,$c2" FU_CONFIG[rgb_priority]=none
udev_text=$(fu_udev_rules | grep -v "^#")
want='SUBSYSTEM=="video4linux", ENV{ID_PATH}=="pci-0000:00:99.0-usb-0:1:1.2", ATTR{index}=="0", SYMLINK+="v4l/by-id/face-unlock-ir", OPTIONS+="link_priority=100"
SUBSYSTEM=="video4linux", ENV{ID_PATH}=="pci-0000:00:99.0-usb-0:7.1:1.2", ATTR{index}=="0", SYMLINK+="v4l/by-id/face-unlock-ir", OPTIONS+="link_priority=90"'
[[ $udev_text == "$want" ]] && ok "priority: udev rule text" || bad "priority: udev rule text: $udev_text"
links=$(mktemp -d)
FU_LINK_DIR=$links
[[ $(fu_camera ir) == "${FU_CONFIG[ir_device]}" ]] && ok "priority: no camera connected falls back to ir_device" || bad "priority: fallback"
ln -s /dev/null "$links/face-unlock-ir"
[[ $(fu_camera ir) == "$links/face-unlock-ir" ]] && ok "priority: uses the udev link" || bad "priority: udev link"
FU_CONFIG[ir_priority]=none
[[ $(fu_camera ir) == "${FU_CONFIG[ir_device]}" ]] && ok "priority: no list ignores the link" || bad "priority: no list"
rm -rf -- "$links"
FU_LINK_DIR=/dev/v4l/by-id

# ---- camera priority: the CLI with fake sudo, udevadm and howdy
ctmp=$(mktemp -d)
mkdir -p "$ctmp/bin" "$ctmp/home"
cat >"$ctmp/bin/sudo" <<'SH'
#!/usr/bin/env bash
[[ $1 == -v ]] && exit 0
[[ $1 == -n ]] && shift
exec "$@"
SH
cat >"$ctmp/bin/udevadm" <<'SH'
#!/usr/bin/env bash
echo "udevadm $*" >>"$FAKE_LOG"
SH
cat >"$ctmp/bin/howdy" <<'SH'
#!/usr/bin/env bash
if [[ $1 == set && $2 == device_path ]]; then
  # Same check as howdy-next: other paths are refused.
  case $3 in
    none|/dev/video*|/dev/v4l/by-path/*|/dev/v4l/by-id/*) ;;
    *) echo "expected none, /dev/video*, /dev/v4l/by-path/*, or /dev/v4l/by-id/*" >&2; exit 1 ;;
  esac
  sed -i "s|^device_path = .*|device_path = $3|" "$FU_HOWDY_CONFIG"
fi
echo "howdy $*" >>"$FAKE_LOG"
SH
chmod +x "$ctmp/bin/"*
printf '[video]\ndevice_path = /dev/custom-ir\n' >"$ctmp/howdy.ini"
fakecli() {
  HOME=$ctmp/home PATH=$ctmp/bin:$PATH FAKE_LOG=$ctmp/log FU_UDEV_RULES=$ctmp/70-face-unlock.rules \
    FU_HOWDY_CONFIG=$ctmp/howdy.ini bin/face-unlock "$@"
}
fakecli camera priority rgb "$c1" >/dev/null 2>&1
[[ $(sed -n 's/^device_path = //p' "$ctmp/howdy.ini") == /dev/custom-ir ]] \
  && ok "priority cli: an RGB list keeps a custom Howdy device_path" || bad "priority cli: RGB list changed Howdy"
fakecli camera priority ir "${c2#"$bp"/}" "$c1" >/dev/null 2>&1; rc=$?
[[ $rc == 0 ]] && ok "priority cli: set exits 0" || bad "priority cli: set exit $rc"
grep -qx "ir_priority = $c2,$c1" "$ctmp/home/.config/face-unlock/config" \
  && ok "priority cli: short names become by-path names" || bad "priority cli: config line"
grep -qx "ir_device = $c2" "$ctmp/home/.config/face-unlock/config" \
  && ok "priority cli: ir_device follows rank 1" || bad "priority cli: ir_device"
grep -c 'face-unlock-ir' "$ctmp/70-face-unlock.rules" | grep -qx 2 && grep -q 'face-unlock-rgb' "$ctmp/70-face-unlock.rules" \
  && ok "priority cli: rule has both lists" || bad "priority cli: rule file"
grep -q 'udevadm control --reload' "$ctmp/log" && ok "priority cli: udev reloaded" || bad "priority cli: no reload"
[[ $(sed -n 's/^device_path = //p' "$ctmp/howdy.ini") == /dev/v4l/by-id/face-unlock-ir ]] \
  && ok "priority cli: Howdy reads the IR link" || bad "priority cli: Howdy device_path"
mkdir -p "$ctmp/home/.local/state/face-unlock"
printf '{"%s":"Old Camera: Old"}\n' "$c1" >"$ctmp/home/.local/state/face-unlock/camera-names.json"
[[ $(fakecli camera list --json | jq -r --arg p "$c1" 'first(.[] | select(.path == $p and .present == false) | .card)') == "Old Camera: Old" ]] \
  && ok "camera names: a camera that is not connected keeps its saved name" || bad "camera names: saved name"
grep -qF "(Old Camera: Old, not connected)" <<<"$(fakecli camera list)" \
  && ok "camera names: list shows the saved name" || bad "camera names: list text"
fakecli camera priority ir "$c1" "$c1" >/dev/null 2>&1 && bad "priority cli: repeat refused" || ok "priority cli: repeat refused"
fakecli camera priority ir /dev/video0 >/dev/null 2>&1 && bad "priority cli: /dev/video0 refused" || ok "priority cli: /dev/video0 refused"
fakecli camera priority ir clear >/dev/null 2>&1
[[ $(sed -n 's/^device_path = //p' "$ctmp/howdy.ini") == "$c2" ]] \
  && ok "priority cli: clear points Howdy back at ir_device" || bad "priority cli: clear Howdy"
fakecli camera priority rgb clear >/dev/null 2>&1
[[ ! -e $ctmp/70-face-unlock.rules ]] && ok "priority cli: no lists removes the rule" || bad "priority cli: rule left"
fakecli enroll --camera /dev/video0 >/dev/null 2>&1 && bad "enroll: bad camera refused" || ok "enroll: bad camera refused"
# selftest: lines added inside the face-unlock sudo block give FAIL sudo.
pamd=$ctmp/pam.d; mkdir -p "$pamd"
{ echo "#%PAM-1.0"; sed "s|@LIBDIR@|$PWD/lib|g" share/pam/sudo-snippet; } >"$pamd/sudo"
grep -qE '^FAIL +sudo' <<<"$(HOME=$ctmp/home FU_PAM_DIR=$pamd bin/face-unlock selftest 2>/dev/null)" \
  && bad "selftest: the clean sudo block is not FAIL" || ok "selftest: the clean sudo block is not FAIL"
sed -i '/pam_howdy.so/i auth optional pam_exec.so quiet /usr/bin/linux-enable-ir-emitter run' "$pamd/sudo"
grep -qE '^FAIL +sudo +lines were added' <<<"$(HOME=$ctmp/home FU_PAM_DIR=$pamd bin/face-unlock selftest 2>/dev/null)" \
  && ok "selftest: an added line in the sudo block is FAIL" || bad "selftest: added line not caught"
rm -rf -- "$ctmp"

# ---- shellcheck
if command -v shellcheck >/dev/null; then
  expect 0 "shellcheck" shellcheck -x -P lib bin/face-unlock lib/pam-gate lib/common.sh install.sh uninstall.sh share/hooks/face-unlock.hook tests/run.sh tests/render-ui.sh tests/compile-lock.sh
fi
python3 -m py_compile lib/attention.py lib/posecheck.py && ok "python: compiles" || bad "python: compiles"

printf '\n%d passed, %d failed\n' "$pass" "$fail"
(( fail == 0 ))
