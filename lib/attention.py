"""face-unlock attention mode: lock the screen when you leave.

Off by default. Turn on with `face-unlock attention on` or from the bar widget.

Every few seconds the daemon opens the IR camera, reads a short burst to catch
a lit IR strobe frame, closes the camera, and looks for a face (using Howdy's
YuNet detector when available, or OpenCV's Haar cascade as a fallback). If it
sees no face for `attention_away_seconds`, it locks the screen. It publishes
only {present, lastSeen, state} to $XDG_RUNTIME_DIR/face-unlock/attention.json.
It never saves a frame.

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
    "ir_priority": [],
}
RANGES = {"attention_away_seconds": (15, 1800), "attention_interval_seconds": (2, 60)}
LINE = re.compile(r"^\s*([a-z_]+)\s*=\s*([^\s#]+)\s*(#.*)?$")
DEVICE = re.compile(r"^/dev/[A-Za-z0-9._:/-]+$")
# Same rule as fu_bypath_ok in lib/common.sh.
BYPATH = re.compile(r"^/dev/v4l/by-path/[A-Za-z0-9._:-]+-video-index[0-9]{1,2}$")
# The udev rule from `face-unlock camera priority` points this link at the
# present IR camera with the highest rank.
IR_LINK = Path("/dev/v4l/by-id/face-unlock-ir")
YUNET_SCORE = 0.55

HOME = Path.home()
# Fixed path: pam-gate and the CLI read the same file (see bin/face-unlock).
CONFIG = HOME / ".config" / "face-unlock" / "config"
RUNDIR = Path(os.environ.get("XDG_RUNTIME_DIR", f"/run/user/{os.getuid()}")) / "face-unlock"
STATUS = RUNDIR / "attention.json"


def yunet_candidates():
    dirs = [
        Path("/usr/share/howdy/models"),
        Path("/usr/lib/security/howdy/models"),
        Path("/etc/howdy/models"),
        Path("/usr/share/face-unlock/models"),
    ]
    dirs += sorted(Path("/usr/share").glob("opencv*/models"), reverse=True)
    paths = []
    for d in dirs:
        try:
            paths += sorted(d.glob("face_detection_yunet*.onnx"), reverse=True)
        except OSError:
            continue
    return paths


def cascade_candidates():
    paths = []
    data = getattr(cv2, "data", None)
    if data is not None:
        paths.append(Path(data.haarcascades) / "haarcascade_frontalface_default.xml")
    paths += sorted(
        Path("/usr/share").glob("opencv*/haarcascades/haarcascade_frontalface_default.xml"),
        reverse=True,
    )
    paths += [
        Path("/usr/share/opencv5/haarcascades/haarcascade_frontalface_default.xml"),
        Path("/usr/share/opencv4/haarcascades/haarcascade_frontalface_default.xml"),
        Path("/usr/share/opencv/haarcascades/haarcascade_frontalface_default.xml"),
    ]
    return paths


class FaceDetector:
    """Prefers YuNet (accurate on IR frames), falling back to OpenCV Haar cascade."""

    def __init__(self):
        self.yunet_path = None
        self.yunet = None
        self.yunet_size = None
        self.cascade = None

        if hasattr(cv2, "FaceDetectorYN"):
            for p in yunet_candidates():
                if p.is_file() and os.access(p, os.R_OK):
                    self.yunet_path = str(p)
                    break

        if self.yunet_path is None:
            for p in cascade_candidates():
                if p.is_file() and os.access(p, os.R_OK):
                    c = cv2.CascadeClassifier(str(p))
                    if not c.empty():
                        self.cascade = c
                        break

    @property
    def ready(self):
        return self.yunet_path is not None or self.cascade is not None

    def has_face(self, frame):
        if self.yunet_path is not None:
            img = cv2.cvtColor(frame, cv2.COLOR_GRAY2BGR) if frame.ndim == 2 else frame
            h, w = img.shape[:2]
            if self.yunet is None:
                self.yunet = cv2.FaceDetectorYN.create(self.yunet_path, "", (w, h), YUNET_SCORE)
                self.yunet_size = (w, h)
            elif self.yunet_size != (w, h):
                self.yunet.setInputSize((w, h))
                self.yunet_size = (w, h)
            _, faces = self.yunet.detect(img)
            return faces is not None and len(faces) > 0

        gray = frame if frame.ndim == 2 else cv2.cvtColor(frame, cv2.COLOR_BGR2GRAY)
        gray = cv2.equalizeHist(gray)
        faces = self.cascade.detectMultiScale(gray, scaleFactor=1.15, minNeighbors=5, minSize=(80, 80))
        return len(faces) > 0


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
        elif key == "ir_priority":
            cfg[key] = parse_priority(value)
    return cfg


def parse_priority(value):
    """The ranked cameras, or [] for "none" or a bad list (as lib/common.sh)."""
    if value == "none":
        return []
    items = value.split(",")
    if not 1 <= len(items) <= 4 or len(set(items)) != len(items):
        return []
    for item in items:
        if not BYPATH.match(item) or ".." in item or "usbv2" in item:
            return []
    return items


def ir_camera(cfg):
    """The device to open: same order as fu_camera in lib/common.sh."""
    if cfg["ir_priority"]:
        if IR_LINK.exists():
            return str(IR_LINK)
        for path in cfg["ir_priority"]:
            if Path(path).exists():
                return path
    return cfg["ir_device"]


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


EMITTER = Path("/usr/bin/linux-enable-ir-emitter")
EMITTER_CONFIG = Path.home() / ".config" / "linux-enable-ir-emitter.toml"


def emitter_run():
    """linux-enable-ir-emitter v7 has no boot service: apply the user's
    saved controls before the camera opens. Same as fu_emitter_run."""
    if not EMITTER_CONFIG.is_file() or EMITTER_CONFIG.is_symlink() or not os.access(EMITTER, os.X_OK):
        return
    try:
        subprocess.run([str(EMITTER), "run", "--config", str(EMITTER_CONFIG)],
                       stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL,
                       stderr=subprocess.DEVNULL, timeout=3, check=False)
    except (OSError, subprocess.SubprocessError):
        pass


def grab_frame(device):
    emitter_run()
    cap = cv2.VideoCapture(device, cv2.CAP_V4L2)
    try:
        if not cap.isOpened():
            return None
        best = None
        best_mean = -1.0
        # Strobing IR cameras light every second frame and initial frames can be dark:
        # read a short burst and keep the brightest frame.
        for _ in range(6):
            ok, frame = cap.read()
            if not ok or frame is None:
                continue
            mean = float(frame.mean())
            if mean > best_mean:
                best_mean = mean
                best = frame
        return best
    finally:
        cap.release()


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
    detector = FaceDetector()
    if not detector.ready:
        print("attention: no YuNet model or Haar face cascade found", file=sys.stderr)
        return 1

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

        frame = grab_frame(ir_camera(cfg))
        if frame is None:
            # Camera busy (a video call) or broken: never lock on unknown.
            publish("unknown", None, last_seen)
            last_seen = time.monotonic()
        elif detector.has_face(frame):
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
