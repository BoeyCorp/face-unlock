#!/usr/bin/env bash
# Seamless, idempotent installer for face-unlock on Omarchy.
# Guides through packages, IR camera detection, installation, PAM, enrollment,
# model pinning, bar widget setup, and optional Hyprland keybindings.
# Safe to run again: each step checks existing state before changing anything.
set -euo pipefail

REPO_DIR=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)
cd "$REPO_DIR"

PREFIX="/usr/local"
ASSUME_YES=0
SKIP_PACKAGES=0
SKIP_CAMERA=0
SKIP_ENROLL=0
SKIP_BINDINGS=0
SKIP_RESTART=0

usage() {
  cat <<'EOF'
Usage: ./install.sh [options]

Installs and configures face-unlock for Omarchy step by step.

Options:
  -y, --yes            Accept default prompts without asking
  --prefix <dir>       Install prefix for system files (default: /usr/local)
  --skip-packages      Skip checking/installing Arch/AUR packages
  --skip-camera        Skip IR/RGB camera and IR emitter auto-configuration
  --skip-enroll        Skip interactive face enrollment
  --skip-bindings      Skip adding Hyprland lock/lockdown keybindings
  --skip-restart       Do not restart omarchy-shell after setup
  -h, --help           Show this help message
EOF
}

while (( $# > 0 )); do
  case "$1" in
    -y|--yes)        ASSUME_YES=1; shift ;;
    --prefix)        PREFIX="${2:?--prefix requires a directory}"; shift 2 ;;
    --skip-packages) SKIP_PACKAGES=1; shift ;;
    --skip-camera)   SKIP_CAMERA=1; shift ;;
    --skip-enroll)   SKIP_ENROLL=1; shift ;;
    --skip-bindings) SKIP_BINDINGS=1; shift ;;
    --skip-restart)  SKIP_RESTART=1; shift ;;
    -h|--help)       usage; exit 0 ;;
    *)               printf 'install.sh: unknown option: %s\n' "$1" >&2; usage >&2; exit 2 ;;
  esac
done

if (( EUID == 0 )); then
  printf 'install.sh: run as your normal user, not root (sudo is called only when needed).\n' >&2
  exit 1
fi

INTERACTIVE=0
[[ -t 0 && -t 1 ]] && INTERACTIVE=1

step() { printf '\n\033[1;36m==> %s\033[0m\n' "$*"; }
info() { printf '    %s\n' "$*"; }
ok()   { printf '    \033[1;32m✓\033[0m %s\n' "$*"; }
warn() { printf '    \033[1;33m!\033[0m %s\n' "$*"; }
die()  { printf '\033[1;31merror:\033[0m %s\n' "$*" >&2; exit 1; }

ask() { # ask <prompt> [default: y|n]
  local prompt=$1 default=${2:-y} reply
  if (( ASSUME_YES )); then
    [[ $default == y ]]
    return
  fi
  if (( ! INTERACTIVE )); then
    [[ $default == y ]]
    return
  fi
  if [[ $default == y ]]; then
    read -r -p "    $prompt [Y/n] " reply || return 1
    [[ -z $reply || $reply =~ ^[Yy] ]]
  else
    read -r -p "    $prompt [y/N] " reply || return 1
    [[ $reply =~ ^[Yy] ]]
  fi
}

has_howdy_models() {
  local d
  for d in /usr/share/howdy/models /usr/lib/security/howdy/models /etc/howdy/models; do
    if sudo test -d "$d" && sudo find "$d" -maxdepth 1 -type f \( -name '*.onnx' -o -name 'dlib_*.dat' \) | grep -q .; then
      return 0
    fi
  done
  return 1
}

camera_card() {
  v4l2-ctl -d "$1" --info 2>/dev/null | sed -n 's/^[[:space:]]*Card type[[:space:]]*:[[:space:]]*//p' | head -n1 || true
}

# detect_cameras: fill IR_CAMS and RGB_CAMS with every camera of each kind.
# A camera with GREY is IR, also when it gives YUYV too.
detect_cameras() {
  IR_CAMS=()
  RGB_CAMS=()
  [[ -d /dev/v4l/by-path ]] || return 0
  local path fmts
  for path in /dev/v4l/by-path/*; do
    [[ -e $path && $path != *usbv2* ]] || continue
    fmts=$(v4l2-ctl -d "$path" --list-formats 2>/dev/null || true)
    if grep -qE "'(GREY|Y16 |Y8  )'" <<<"$fmts"; then
      IR_CAMS+=("$path")
    elif grep -qE "'(MJPG|YUYV)'" <<<"$fmts"; then
      RGB_CAMS+=("$path")
    fi
  done
}

# choose_order <label> <camera>...: set ORDER to the cameras in the rank order
# you type (at most 4). Without a terminal, or on Enter, keep the given order.
choose_order() {
  local label=$1 i reply n
  shift
  local -a cams=("$@") picked=()
  local -A used=()
  info "Found ${#cams[@]} $label cameras:"
  for i in "${!cams[@]}"; do
    info "  $((i + 1)). ${cams[$i]##*/} ($(camera_card "${cams[$i]}"))"
  done
  ORDER=("${cams[@]:0:4}")
  (( INTERACTIVE && ! ASSUME_YES )) || return 0
  while true; do
    read -r -p "    Type the $label camera order, rank 1 first (for example: 2 1). Enter keeps this order: " reply || return 0
    [[ -n $reply ]] || return 0
    picked=() used=()
    for n in $reply; do
      if [[ $n =~ ^[0-9]+$ ]] && (( n >= 1 && n <= ${#cams[@]} )) && [[ -z ${used[$n]:-} ]]; then
        used[$n]=1
        picked+=("${cams[$((n - 1))]}")
      else
        picked=()
        break
      fi
    done
    if (( ${#picked[@]} >= 1 && ${#picked[@]} <= 4 )); then
      ORDER=("${picked[@]}")
      return 0
    fi
    warn "Type 1 to 4 different numbers from the list, separated by spaces."
  done
}

# ------------------------------------------------------------------ 1. Packages
if (( ! SKIP_PACKAGES )); then
  step "Checking required packages"
  req_repo=(jq v4l-utils patch)
  opt_repo=(python-opencv ffmpeg)
  req_aur=(howdy-next)
  opt_aur=(linux-enable-ir-emitter)

  missing_req_repo=()
  missing_opt_repo=()
  missing_req_aur=()
  missing_opt_aur=()

  for pkg in "${req_repo[@]}"; do pacman -Q "$pkg" >/dev/null 2>&1 || missing_req_repo+=("$pkg"); done
  for pkg in "${opt_repo[@]}"; do pacman -Q "$pkg" >/dev/null 2>&1 || missing_opt_repo+=("$pkg"); done
  for pkg in "${req_aur[@]}";  do pacman -Q "$pkg" >/dev/null 2>&1 || missing_req_aur+=("$pkg"); done
  for pkg in "${opt_aur[@]}";  do pacman -Q "$pkg" >/dev/null 2>&1 || missing_opt_aur+=("$pkg"); done

  all_missing=("${missing_req_repo[@]}" "${missing_opt_repo[@]}" "${missing_req_aur[@]}" "${missing_opt_aur[@]}")
  if (( ${#all_missing[@]} == 0 )); then
    ok "All packages are already installed."
  else
    aur_helper=""
    if command -v yay >/dev/null; then aur_helper=yay
    elif command -v paru >/dev/null; then aur_helper=paru
    fi

    if (( ${#missing_req_repo[@]} + ${#missing_req_aur[@]} > 0 )); then
      info "Missing required packages: ${missing_req_repo[*]} ${missing_req_aur[*]}"
    fi
    if (( ${#missing_opt_repo[@]} + ${#missing_opt_aur[@]} > 0 )); then
      info "Missing recommended packages: ${missing_opt_repo[*]} ${missing_opt_aur[*]}"
    fi

    if [[ -n $aur_helper ]]; then
      info "Command: $aur_helper -S --needed ${all_missing[*]}"
      if ask "Install missing packages with $aur_helper?" y; then
        "$aur_helper" -S --needed "${all_missing[@]}"
        ok "Packages installed."
      elif (( ${#missing_req_repo[@]} + ${#missing_req_aur[@]} > 0 )); then
        die "Required packages are missing (${missing_req_repo[*]} ${missing_req_aur[*]}). Install them and re-run ./install.sh."
      fi
    elif (( ${#missing_req_aur[@]} == 0 )); then
      repo_missing=("${missing_req_repo[@]}" "${missing_opt_repo[@]}")
      if (( ${#repo_missing[@]} > 0 )) && ask "Install repo packages with pacman (${repo_missing[*]})?" y; then
        sudo pacman -S --needed "${repo_missing[@]}"
      fi
      if (( ${#missing_opt_aur[@]} > 0 )); then
        warn "Optional AUR package not installed: ${missing_opt_aur[*]} (install with yay or paru if your IR emitter needs it)."
      fi
    else
      die "Missing AUR package(s): ${missing_req_aur[*]}. Install yay or paru, run 'yay -S ${all_missing[*]}', then re-run ./install.sh."
    fi
  fi
fi

# ------------------------------------------------------------------ 2. Models & camera
if (( ! SKIP_CAMERA )); then
  step "Checking Howdy models and IR camera"
  if command -v howdy >/dev/null; then
    if has_howdy_models; then
      ok "Howdy detection models are already downloaded."
    elif ask "Download Howdy face detection models now? (sudo howdy download-models)" y; then
      sudo howdy download-models
      ok "Howdy models downloaded."
    else
      warn "Skipped model download. Run 'sudo howdy download-models' before enrolling."
    fi
  else
    warn "howdy is not in PATH; skipping model and camera configuration."
  fi

  detect_cameras
  IR_CAM="" RGB_CAM="" IR_ORDER=() RGB_ORDER=()
  if (( ${#IR_CAMS[@]} > 1 )); then
    choose_order IR "${IR_CAMS[@]}"
    IR_ORDER=("${ORDER[@]}")
    IR_CAM=${IR_ORDER[0]}
    ok "IR camera order: ${IR_ORDER[*]##*/}"
    info "Howdy uses the connected IR camera with the highest rank (set after the install)."
  elif (( ${#IR_CAMS[@]} == 1 )); then
    IR_CAM=${IR_CAMS[0]}
    ir_card=$(camera_card "$IR_CAM")
    ok "Detected IR camera: $IR_CAM${ir_card:+ ($ir_card)}"
    if command -v howdy >/dev/null; then
      cur_dev=$(sudo -n sed -n 's/^[[:space:]]*device_path[[:space:]]*=[[:space:]]*//p' /etc/howdy/config.ini 2>/dev/null | head -n1 || true)
      if [[ $cur_dev == "$IR_CAM" ]]; then
        ok "Howdy device_path already points to this IR camera."
      elif ask "Configure Howdy to use $IR_CAM?" y; then
        sudo howdy set device_path "$IR_CAM"
        ok "Howdy device_path set."
      fi
    fi
  else
    warn "No GREY/IR camera auto-detected under /dev/v4l/by-path/. You can set ir_device later."
  fi

  if (( ${#RGB_CAMS[@]} > 1 )); then
    choose_order RGB "${RGB_CAMS[@]}"
    RGB_ORDER=("${ORDER[@]}")
    RGB_CAM=${RGB_ORDER[0]}
    ok "RGB camera order: ${RGB_ORDER[*]##*/}"
  elif (( ${#RGB_CAMS[@]} == 1 )); then
    RGB_CAM=${RGB_CAMS[0]}
    ok "Detected RGB camera: $RGB_CAM"
  fi

  emitter_major=""
  if command -v linux-enable-ir-emitter >/dev/null; then
    emitter_major=$(linux-enable-ir-emitter --version 2>/dev/null | awk 'NR == 1 { split($2, v, "."); print v[1] }')
  fi
  if [[ $emitter_major =~ ^[0-9]+$ ]] && (( emitter_major >= 7 )); then
    # v7 has no boot service. face-unlock runs `linux-enable-ir-emitter run`
    # as the user before each scan. Do not run its `setup-howdy`: it adds a
    # PAM line inside the face-unlock sudo block and moves its jumps.
    if [[ -f $HOME/.config/linux-enable-ir-emitter.toml ]]; then
      ok "linux-enable-ir-emitter v$emitter_major is configured. face-unlock runs it before each scan."
    elif grep -qs 'status: success' /etc/linux-enable-ir-emitter/*.ini; then
      if ask "Migrate the linux-enable-ir-emitter v6 config to v7 now? (connect the IR camera first)" y; then
        linux-enable-ir-emitter migrate && ok "IR emitter config migrated."
      fi
    elif (( INTERACTIVE )) && ask "Configure linux-enable-ir-emitter? (skip if your IR LED already flashes on its own)" n; then
      linux-enable-ir-emitter configure && ok "IR emitter configured."
    fi
  elif command -v linux-enable-ir-emitter >/dev/null; then
    if systemctl is-active --quiet linux-enable-ir-emitter.service 2>/dev/null || systemctl is-enabled --quiet linux-enable-ir-emitter.service 2>/dev/null; then
      ok "linux-enable-ir-emitter.service is already enabled."
    elif compgen -G '/etc/linux-enable-ir-emitter/*.ini' >/dev/null 2>&1; then
      if ask "IR emitter config found; enable linux-enable-ir-emitter.service now?" y; then
        sudo systemctl enable --now linux-enable-ir-emitter.service
        ok "IR emitter service enabled."
      fi
    elif (( INTERACTIVE )) && ask "Configure & enable linux-enable-ir-emitter? (skip if your IR LED already flashes on its own)" n; then
      sudo linux-enable-ir-emitter configure -m -g
      sudo systemctl enable --now linux-enable-ir-emitter.service
      ok "IR emitter configured and enabled."
    fi
  fi
fi

# ------------------------------------------------------------------ 3. Install files & setup
step "Installing face-unlock to $PREFIX"
sudo make -s install PREFIX="$PREFIX"
ok "System files installed."

export PATH="$PREFIX/bin:$PATH"

step "Running user setup (config, lock screen patch, update hook, plugin)"
face-unlock setup
ok "User setup complete."

if (( ! SKIP_CAMERA )); then
  # More than one camera of a kind: a priority list and its udev rule. The
  # command also sets <kind>_device to rank 1 and Howdy to the IR link.
  if (( ${#IR_ORDER[@]} > 1 )); then
    face-unlock camera priority ir "${IR_ORDER[@]}" >/dev/null && ok "IR camera priority set (face-unlock camera list)"
  elif [[ -n ${IR_CAM:-} ]]; then
    face-unlock config set ir_device "$IR_CAM" >/dev/null && ok "face-unlock ir_device = $IR_CAM"
  fi
  if (( ${#RGB_ORDER[@]} > 1 )); then
    face-unlock camera priority rgb "${RGB_ORDER[@]}" >/dev/null && ok "RGB camera priority set"
  elif [[ -n ${RGB_CAM:-} ]]; then
    face-unlock config set rgb_device "$RGB_CAM" >/dev/null && ok "face-unlock rgb_device = $RGB_CAM"
  fi
fi

# Clean up legacy v1 shims if present.
for old in "$HOME/.local/bin/fprintd-list" "$HOME/.local/bin/omarchy-system-lock"; do
  if [[ -e $old ]]; then
    mv -- "$old" "$old.face-unlock-old"
    warn "Moved legacy $old out of PATH (kept as $old.face-unlock-old)."
  fi
done
if [[ -e /usr/local/bin/omarchy-face-unlock-delay ]]; then
  warn "Legacy /usr/local/bin/omarchy-face-unlock-delay found. Remove it with: sudo rm /usr/local/bin/omarchy-face-unlock-delay"
fi

# ------------------------------------------------------------------ 4. PAM
step "Configuring PAM for the lock screen"
if face-unlock pam status 2>/dev/null | grep -q 'installed'; then
  ok "PAM include (/etc/pam.d/face-unlock) is already installed."
else
  info "This adds /etc/pam.d/face-unlock and includes it in omarchy-lock-fingerprint."
  info "Your password stack (omarchy-lock-password) is never modified."
  info "Face for sudo stays OFF by default."
  if ask "Enable face unlock in PAM for the lock screen?" y; then
    face-unlock pam enable
    ok "PAM enabled."
  else
    warn "Skipped PAM setup. Run 'face-unlock pam enable' when ready."
  fi
fi

# ------------------------------------------------------------------ 5. Enroll & model pins
if (( ! SKIP_ENROLL )); then
  step "Face enrollment and model hash pinning"
  if face-unlock status --json 2>/dev/null | jq -e '.enrolled == true' >/dev/null 2>&1; then
    ok "A face is already enrolled."
  elif (( INTERACTIVE )) && ask "Enroll your face now (5 guided head poses)?" y; then
    face-unlock enroll
    ok "Face enrolled."
  else
    info "Run 'face-unlock enroll' when ready to enroll your face."
  fi
  # Models from one camera can match badly on another: offer each other
  # ranked IR camera that is connected.
  if (( ! SKIP_CAMERA && ${#IR_ORDER[@]} > 1 && INTERACTIVE )); then
    for cam in "${IR_ORDER[@]:1}"; do
      [[ -e $cam ]] || continue
      if ask "Enroll your face on the IR camera ${cam##*/} too ($(camera_card "$cam"))?" y; then
        face-unlock enroll --camera "$cam" && ok "Face enrolled on ${cam##*/}."
      else
        info "Later: face-unlock enroll --camera $cam"
      fi
    done
  fi

  if [[ -f /etc/face-unlock/models.sha256 ]]; then
    ok "Howdy model SHA-256 pins are already present."
  elif command -v howdy >/dev/null && has_howdy_models; then
    if ask "Pin SHA-256 hashes of the Howdy models now?" y; then
      face-unlock models pin
      ok "Model hashes pinned."
    fi
  fi
fi

# ------------------------------------------------------------------ 6. Bar widget & shell
step "Adding Face Unlock to the Omarchy bar"
if command -v omarchy >/dev/null; then
  shell_json="$HOME/.config/omarchy/shell.json"
  if [[ -f $shell_json ]] && jq -e '.. | objects | select(.id? == "boeycorp.face-unlock")' "$shell_json" >/dev/null 2>&1; then
    ok "boeycorp.face-unlock is already on the bar."
  elif ask "Add the Face Unlock widget to the right side of the Omarchy bar?" y; then
    omarchy bar put boeycorp.face-unlock --section right
    ok "Added boeycorp.face-unlock to the bar."
  fi

  if (( ! SKIP_RESTART )); then
    if ask "Restart omarchy-shell now to load the plugin and lock screen?" y; then
      omarchy restart shell >/dev/null 2>&1 || true
      ok "Omarchy shell restarted."
    fi
  fi
else
  warn "'omarchy' CLI not found in PATH; add the widget manually with: omarchy bar put boeycorp.face-unlock --section right"
fi

# ------------------------------------------------------------------ 7. Optional Hyprland keybindings
if (( ! SKIP_BINDINGS )); then
  bindings="$HOME/.config/hypr/bindings.lua"
  step "Optional Hyprland keybindings"
  if [[ -f $bindings ]] && grep -q 'face-unlock lock' "$bindings"; then
    ok "face-unlock keybindings are already in $bindings."
  elif [[ -f $bindings ]]; then
    info "Suggested bindings for $bindings:"
    info '  hl.unbind("SUPER + CTRL + L")'
    info '  o.bind("SUPER + CTRL + L", "Lock system", "face-unlock lock")'
    info '  o.bind("SUPER + ALT + L", "Lockdown (password only)", "face-unlock lock --panic")'
    if ask "Append these bindings to $bindings? (a backup will be saved first)" n; then
      cp -a -- "$bindings" "$bindings.face-unlock-backup"
      cat >>"$bindings" <<'LUA'

-- face-unlock: lock and lockdown (password-only) shortcuts
hl.unbind("SUPER + CTRL + L")
o.bind("SUPER + CTRL + L", "Lock system", "face-unlock lock")
o.bind("SUPER + ALT + L", "Lockdown (password only)", "face-unlock lock --panic")
LUA
      ok "Bindings appended (backup at $bindings.face-unlock-backup)."
    else
      info "Skipped. You can add them later — see docs/CONFIGURATION.md."
    fi
  else
    info "$bindings not found; skipping keybindings."
  fi
fi

# ------------------------------------------------------------------ 8. Self-test
step "Running self-test"
face-unlock selftest || true

printf '\n\033[1;32mface-unlock installation finished.\033[0m\n'
printf '  • Click the Face Unlock icon in the bar (or run: face-unlock settings)\n'
printf '  • Preview the lock screen safely: face-unlock preview scanning\n'
printf '  • Remove everything anytime: %s/uninstall.sh\n\n' "$REPO_DIR"
