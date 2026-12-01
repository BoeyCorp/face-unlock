"""face-unlock attention mode: lock the screen when you leave.

Off by default. Turn on with `face-unlock attention on` or from the bar widget.

Every few seconds the daemon opens the IR camera, reads one frame, closes the
camera, and looks for a face. If it sees no face for `attention_away_seconds`,
it locks the screen. It publishes only {present, lastSeen, state} to
$XDG_RUNTIME_DIR/face-unlock/attention.json. It never saves a frame.

Safety rules:
  * If the camera is busy or fails, the state is "unknown". Unknown never locks.
  * While the screen is locked, the camera stays closed (Howdy needs it).
  * On battery power the daemon sleeps, unless attention_on_battery = true.
  * In privacy mode (enabled = false) the camera stays closed.
"""

import json
import os
import re
import signal
import subprocess
import sys
import threading
import time
from pathlib import Path

import cv2

DEFAULTS = {
    "enabled": True,
    "attention_away_seconds": 60,
    "attention_interval_seconds": 5,
    "attention_on_battery": False,
    "ir_device": "/dev/v4l/by-path/pci-0000:00:14.0-usb-0:2:1.2-video-index0",
}
RANGES = {"attention_away_seconds": (15, 1800), "attention_interval_seconds": (2, 60)}
LINE = re.compile(r"^\s*([a-z_]+)\s*=\s*([^\s#]+)\s*(#.*)?$")
DEVICE = re.compile(r"^/dev/[A-Za-z0-9._:/-]+$")

HOME = Path.home()
# Fixed path: pam-gate and the CLI read the same file (see bin/face-unlock).
CONFIG = HOME / ".config" / "face-unlock" / "config"
RUNDIR = Path(os.environ.get("XDG_RUNTIME_DIR", f"/run/user/{os.getuid()}")) / "face-unlock"
STATUS = RUNDIR / "attention.json"

def cascade_candidates():
    paths = []
    data = getattr(cv2, "data", None)
    if data is not None:
        paths.append(Path(data.haarcascades) / "haarcascade_frontalface_default.xml")
    paths += [
        Path("/usr/share/opencv4/haarcascades/haarcascade_frontalface_default.xml"),
        Path("/usr/share/opencv/haarcascades/haarcascade_frontalface_default.xml"),
    ]
    return paths


def load_config():
    cfg = dict(DEFAULTS)
    try:
        lines = CONFIG.read_text(errors="replace").splitlines()[:200]
    except OSError:
        return cfg
    for line in lines:
        m = LINE.match(line[:256])
        if not m or m.group(1) not in DEFAULTS:
            continue
        key, value = m.group(1), m.group(2)
        if key in RANGES and value.isdigit():
            lo, hi = RANGES[key]
            if lo <= int(value) <= hi:
                cfg[key] = int(value)
        elif key in ("attention_on_battery", "enabled") and value in ("true", "false"):
            cfg[key] = value == "true"
        elif key == "ir_device" and DEVICE.match(value) and ".." not in value:
            cfg[key] = value
    return cfg


def on_battery():
    """True only when mains supplies exist and none of them is online."""
    mains = []
    for supply in Path("/sys/class/power_supply").glob("*"):
        try:
            if (supply / "type").read_text().strip() in ("Mains", "USB"):
                mains.append((supply / "online").read_text().strip() == "1")
        except OSError:
            continue
    return bool(mains) and not any(mains)


def screen_locked():
    try:
        out = subprocess.run(["omarchy-shell", "lock", "isLocked"], capture_output=True,
                             text=True, timeout=3).stdout.strip()
    except (OSError, subprocess.TimeoutExpired):
        return None
    return {"true": True, "false": False}.get(out)


def grab_frame(device):
    cap = cv2.VideoCapture(device, cv2.CAP_V4L2)
    try:
        if not cap.isOpened():
            return None
        frame = None
        # The first frames after the IR emitter starts are often dark.
        for _ in range(4):
            ok, frame = cap.read()
            if not ok:
                return None
        return frame
    finally:
        cap.release()


def face_in(frame, cascade):
    gray = frame if frame.ndim == 2 else cv2.cvtColor(frame, cv2.COLOR_BGR2GRAY)
    gray = cv2.equalizeHist(gray)
    faces = cascade.detectMultiScale(gray, scaleFactor=1.15, minNeighbors=5, minSize=(80, 80))
    return len(faces) > 0


def lock_screen():
    try:
        subprocess.run(["face-unlock", "lock"], timeout=10, check=False)
    except (OSError, subprocess.TimeoutExpired) as err:
        print(f"attention: lock failed: {err}", file=sys.stderr)


def publish(state, present, last_seen):
    RUNDIR.mkdir(mode=0o700, exist_ok=True)
    tmp = STATUS.with_suffix(".tmp")
    # last_seen is monotonic; publish it as wall-clock time.
    seen_wall = time.time() - (time.monotonic() - last_seen)
    tmp.write_text(json.dumps({"state": state, "present": present,
                               "lastSeen": int(seen_wall), "updated": int(time.time())}))
    os.chmod(tmp, 0o600)
    os.replace(tmp, STATUS)


def main():
    cascade_path = next((p for p in cascade_candidates() if p.is_file()), None)
    if cascade_path is None:
        print("attention: no Haar face cascade found", file=sys.stderr)
        return 1
    cascade = cv2.CascadeClassifier(str(cascade_path))

    # An Event, not a flag: time.sleep() would finish its whole wait after
    # SIGTERM (PEP 475), and `systemctl stop` would hang for up to a minute.
    stop = threading.Event()

    def handle(_sig, _frame):
        stop.set()

    signal.signal(signal.SIGTERM, handle)
    signal.signal(signal.SIGINT, handle)

    last_seen = time.monotonic()
    while not stop.is_set():
        cfg = load_config()
        interval = cfg["attention_interval_seconds"]
        if not cfg["enabled"]:
            # Privacy mode: no camera use at all.
            publish("paused", None, last_seen)
            last_seen = time.monotonic()
            stop.wait(10)
            continue
        locked = screen_locked()
        if locked is not False:
            # Locked, or the lock state is unknown: keep the camera closed.
            publish("locked" if locked else "unknown", None, last_seen)
            last_seen = time.monotonic()
            stop.wait(max(interval, 5))
            continue
        if on_battery() and not cfg["attention_on_battery"]:
            publish("battery", None, last_seen)
            last_seen = time.monotonic()
            stop.wait(30)
            continue

        frame = grab_frame(cfg["ir_device"])
        if frame is None:
            # Camera busy (a video call) or broken: never lock on unknown.
            publish("unknown", None, last_seen)
            last_seen = time.monotonic()
        elif face_in(frame, cascade):
            last_seen = time.monotonic()
            publish("watching", True, last_seen)
        else:
            away = time.monotonic() - last_seen
            publish("watching", False, last_seen)
            if away >= cfg["attention_away_seconds"]:
                lock_screen()
                last_seen = time.monotonic()
        stop.wait(interval)

    try:
        STATUS.unlink()
    except OSError:
        pass
    return 0


if __name__ == "__main__":
    sys.exit(main())
