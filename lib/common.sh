# shellcheck shell=bash
# Shared helpers for face-unlock. Sourced by bin/face-unlock and lib/pam-gate.
# shellcheck disable=SC2034  # variables are used by the scripts that source this file
#
# Nothing here sources user files as shell code. The config file is parsed
# line by line, and every value is checked against a fixed type and range,
# and a bad value must never turn a security rule off.

FU_VERSION="2.0.1"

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
)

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
    *) return 1 ;;
  esac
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
