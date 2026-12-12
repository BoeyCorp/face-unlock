# shellcheck shell=bash
# Shared helpers for face-unlock. Sourced by bin/face-unlock and lib/pam-gate.
# shellcheck disable=SC2034  # variables are used by the scripts that source this file
#
# Nothing here sources user files as shell code. The config file is parsed
# line by line, and every value is checked against a fixed type and range,
# and a bad value must never turn a security rule off.

FU_VERSION="2.1.0"

# Default settings. Keep in sync with share/config.default.
declare -gA FU_DEFAULTS=(
  [enabled]=true
  [grace_seconds]=4
  [scan_attempts]=2
  [lockout_failures]=5
  [lockout_seconds]=300
  [sounds]=true
  [snapshots]=false
  [snapshot_after]=3
  [snapshot_retention_days]=30
  [attention]=false
  [attention_away_seconds]=60
  [attention_interval_seconds]=5
  [attention_on_battery]=false
  [sudo_confirm_seconds]=30
  [ir_device]=/dev/v4l/by-path/pci-0000:00:14.0-usb-0:2:1.2-video-index0
  [rgb_device]=/dev/v4l/by-path/pci-0000:00:14.0-usb-0:2:1.0-video-index0
  [ir_priority]=none
  [rgb_priority]=none
)

# type:min:max for each key. "bool" and "path" take no range.
declare -gA FU_TYPES=(
  [enabled]=bool
  [grace_seconds]=int:0:10
  [scan_attempts]=int:1:10
  [lockout_failures]=int:1:20
  [lockout_seconds]=int:30:3600
  [sounds]=bool
  [snapshots]=bool
  [snapshot_after]=int:1:20
  [snapshot_retention_days]=int:1:365
  [attention]=bool
  [attention_away_seconds]=int:15:1800
  [attention_interval_seconds]=int:2:60
  [attention_on_battery]=bool
  [sudo_confirm_seconds]=int:10:120
  [ir_device]=path
  [rgb_device]=path
  [ir_priority]=pathlist:1:4
  [rgb_priority]=pathlist:1:4
)

# Directory of the udev priority links (face-unlock-ir, face-unlock-rgb).
# howdy-next accepts only /dev/video*, /dev/v4l/by-path/* or /dev/v4l/by-id/*
# as device_path, so the links live in by-id. Tests change it.
FU_LINK_DIR=${FU_LINK_DIR:-/dev/v4l/by-id}

declare -gA FU_CONFIG=()

# fu_user_home <user>: the home directory from the passwd database, not $HOME.
fu_user_home() {
  getent passwd "$1" | cut -d: -f6
}

# fu_validate <key> <value>: exit 0 when the value fits the type of the key.
fu_validate() {
  local key=$1 value=$2 spec type min max
  [[ -n $key ]] || return 1
  spec=${FU_TYPES[$key]:-}
  [[ -n $spec ]] || return 1
  IFS=: read -r type min max <<<"$spec"
  case $type in
    bool) [[ $value == true || $value == false ]] ;;
    int)
      [[ $value =~ ^[0-9]{1,5}$ ]] || return 1
      (( 10#$value >= min && 10#$value <= max ))
      ;;
    path) [[ $value =~ ^/dev/[A-Za-z0-9._:/-]+$ && $value != *..* ]] ;;
    pathlist)
      # "none", or 1 to max stable by-path names, comma-separated, no repeats.
      [[ $value == none ]] && return 0
      [[ $value != ,* && $value != *, && $value != *,,* ]] || return 1
      local -a items
      local item
      local -A seen=()
      IFS=, read -ra items <<<"$value"
      (( ${#items[@]} >= min && ${#items[@]} <= max )) || return 1
      for item in "${items[@]}"; do
        fu_bypath_ok "$item" || return 1
        [[ -z ${seen[$item]:-} ]] || return 1
        seen[$item]=1
      done
      ;;
    *) return 1 ;;
  esac
}

# fu_bypath_ok <path>: exit 0 for a stable /dev/v4l/by-path/<ID_PATH>-video-index<N>
# name. The udev rule matches on ID_PATH, so the name must not hold udev glob
# characters. The usbv2 names use a different udev key: refuse them.
fu_bypath_ok() {
  [[ $1 =~ ^/dev/v4l/by-path/[A-Za-z0-9._:-]+-video-index[0-9]{1,2}$ && $1 != *..* && $1 != *usbv2* ]]
}

# fu_priority_list <ir|rgb>: print the ranked cameras, one per line, rank 1 first.
fu_priority_list() {
  local list=${FU_CONFIG[${1}_priority]:-none}
  [[ $list == none ]] && return 0
  tr ',' '\n' <<<"$list"
}

# linux-enable-ir-emitter v7 has no boot service: a program must run
# `linux-enable-ir-emitter run` before it uses the camera. Its config lives in
# the user's home. Its own `setup-howdy` adds a PAM line before pam_howdy in
# every file in /etc/pam.d, which breaks the jump counts of the face-unlock
# sudo block. So face-unlock runs the emitter itself, as the user.
# The path is fixed on purpose: pam-gate must not take it from the environment.
FU_EMITTER=/usr/bin/linux-enable-ir-emitter

# fu_emitter_major: the major version of linux-enable-ir-emitter, or nothing.
fu_emitter_major() {
  local v
  [[ -x $FU_EMITTER ]] || return 1
  v=$("$FU_EMITTER" --version 2>/dev/null | awk 'NR == 1 { print $2 }')
  v=${v%%.*}
  [[ $v =~ ^[0-9]+$ ]] || return 1
  printf '%s\n' "$v"
}

# fu_emitter_config <home>: the v7 config file of that user.
fu_emitter_config() {
  printf '%s/.config/linux-enable-ir-emitter.toml\n' "$1"
}

# fu_emitter_run <home>: v7 only. Apply the user's saved emitter controls.
# Never fails and never waits more than 3 s: a missing emitter must not stop
# a face scan. Run it as the user, never as root.
fu_emitter_run() {
  local cfg major
  (( EUID != 0 )) || return 0
  cfg=$(fu_emitter_config "$1")
  [[ -f $cfg && ! -L $cfg ]] || return 0
  major=$(fu_emitter_major) || return 0
  (( major >= 7 )) || return 0
  timeout 3s "$FU_EMITTER" run --config "$cfg" </dev/null >/dev/null 2>&1 || true
}

# fu_camera <ir|rgb>: print the device to open. With a priority list, use the
# udev link (the highest-ranked camera that is present), else the first ranked
# camera that is present. Without a list, use <kind>_device.
fu_camera() {
  local kind=$1 p
  if [[ ${FU_CONFIG[${kind}_priority]:-none} != none ]]; then
    if [[ -e $FU_LINK_DIR/face-unlock-$kind ]]; then
      printf '%s\n' "$FU_LINK_DIR/face-unlock-$kind"
      return
    fi
    while IFS= read -r p; do
      [[ -e $p ]] && { printf '%s\n' "$p"; return; }
    done < <(fu_priority_list "$kind")
  fi
  printf '%s\n' "${FU_CONFIG[${kind}_device]}"
}

# fu_udev_rules: print the udev rules for the priority lists. Each ranked
# camera claims the same link. udev gives the link to the present camera with
# the highest link_priority, and moves it when that camera goes away.
fu_udev_rules() {
  local kind p name prio
  printf '%s\n' "# Written by face-unlock (face-unlock camera priority). Do not edit:" \
    "# run 'face-unlock camera priority' to change the order."
  for kind in ir rgb; do
    prio=100
    while IFS= read -r p; do
      name=${p#/dev/v4l/by-path/}
      [[ $name =~ ^(.+)-video-index([0-9]{1,2})$ ]] || continue
      printf 'SUBSYSTEM=="video4linux", ENV{ID_PATH}=="%s", ATTR{index}=="%s", SYMLINK+="v4l/by-id/face-unlock-%s", OPTIONS+="link_priority=%d"\n' \
        "${BASH_REMATCH[1]}" "${BASH_REMATCH[2]}" "$kind" "$prio"
      prio=$((prio - 10))
    done < <(fu_priority_list "$kind")
  done
}

# fu_load_config <config-file>: fill FU_CONFIG with defaults, then with valid
# values from the file. Bad lines are ignored, so a broken file can never
# turn a security setting off by accident: the default applies instead.
fu_load_config() {
  local file=$1 line key value
  local k
  for k in "${!FU_DEFAULTS[@]}"; do FU_CONFIG[$k]=${FU_DEFAULTS[$k]}; done
  [[ -f $file && ! -L $file && -r $file ]] || return 0
  # Read at most 200 lines of at most 256 bytes each.
  while IFS= read -r line || [[ -n $line ]]; do
    line=${line:0:256}
    [[ $line =~ ^[[:space:]]*([a-z_]+)[[:space:]]*=[[:space:]]*([^[:space:]#]+)[[:space:]]*(#.*)?$ ]] || continue
    key=${BASH_REMATCH[1]}
    value=${BASH_REMATCH[2]}
    if fu_validate "$key" "$value"; then
      FU_CONFIG[$key]=$value
    fi
  done < <(head -n 200 -- "$file" | head -c 51200)
}

# fu_runtime_dir <uid>: the per-user state directory on tmpfs. It is cleared
# at reboot, so a lockdown or a lockout never survives a power cycle by mistake.
fu_runtime_dir() {
  printf '/run/user/%s/face-unlock' "$1"
}

# fu_safe_dir <dir> <uid>: exit 0 when the directory is a real directory that
# the user owns. Refuse symlinks, so root never follows a link that the user made.
fu_safe_dir() {
  local dir=$1 uid=$2
  [[ -d $dir && ! -L $dir ]] || return 1
  [[ $(stat -c %u -- "$dir") == "$uid" ]]
}

# fu_read_kv <file> <key>: print the integer value of key=N, or 0.
fu_read_kv() {
  local file=$1 key=$2 line
  [[ -f $file && ! -L $file ]] || { echo 0; return; }
  while IFS= read -r line || [[ -n $line ]]; do
    line=${line:0:64}
    if [[ $line =~ ^${key}=([0-9]{1,12})$ ]]; then
      echo "$((10#${BASH_REMATCH[1]}))"
      return
    fi
  done < <(head -n 20 -- "$file")
  echo 0
}

# fu_write_state <file> <uid> <content>: write atomically. Callers run as the
# user (pam-gate drops root first). -T: never move into a symlinked directory.
fu_write_state() {
  local file=$1 uid=$2 content=$3 tmp
  [[ $(id -u) == "$uid" ]] || return 1
  tmp=$(mktemp -- "${file}.XXXXXX") || return 1
  printf '%s\n' "$content" >"$tmp"
  chmod 600 -- "$tmp"
  mv -fT -- "$tmp" "$file"
}
