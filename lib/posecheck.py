"""face-unlock pose guide for enrollment.

Usage: posecheck.py --device DEV --model YUNET.onnx --pose centre|left|right|up|down
                    [--baseline "YAW PITCH"]

Waits until the face holds the asked pose for about half a second, then
prints "YAW PITCH" and exits 0. Exits 1 after 20 seconds without the pose.
The camera is closed before exit, so Howdy can open it next.

Head pose comes from the five YuNet landmarks:
  yaw   = (nose x - eye midpoint x) / eye distance
  pitch = (nose y - eye midpoint y) / (mouth midpoint y - eye midpoint y)
The values are compared with the centre pose of the same person, not with
fixed numbers, so face shape and camera angle do not matter.
"""

import argparse
import sys
import time

import cv2

YAW_MIN, YAW_MAX = 0.15, 0.45     # left/right: far enough, not too far
PITCH_MIN, PITCH_MAX = 0.10, 0.35  # up/down
CENTRE_MAX = 0.08                  # centre: close to straight
HOLD_FRAMES = 6
TIMEOUT_S = 30
DETECT_SCORE = 0.6   # IR faces score lower than RGB faces


def pose_of(face):
    rx, ry, lx, ly, nx, ny, mrx, mry, mlx, mly = face[4:14]
    eye_x, eye_y = (rx + lx) / 2, (ry + ly) / 2
    mouth_y = (mry + mly) / 2
    eye_dist = max(abs(lx - rx), 1.0)
    span = max(mouth_y - eye_y, 1.0)
    return (nx - eye_x) / eye_dist, (ny - eye_y) / span


def matches(pose, yaw, pitch, base):
    dyaw, dpitch = yaw - base[0], pitch - base[1]
    if pose == "centre":
        return abs(dyaw) < CENTRE_MAX and abs(dpitch) < CENTRE_MAX * 2
    if pose in ("left", "right"):
        return YAW_MIN <= abs(dyaw) <= YAW_MAX and abs(dpitch) < PITCH_MAX
    if pose == "up":
        return -PITCH_MAX <= dpitch <= -PITCH_MIN and abs(dyaw) < YAW_MIN
    if pose == "down":
        return PITCH_MIN <= dpitch <= PITCH_MAX and abs(dyaw) < YAW_MIN
    return False


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--device", required=True)
    ap.add_argument("--model", required=True)
    ap.add_argument("--pose", required=True, choices=["centre", "left", "right", "up", "down"])
    ap.add_argument("--baseline", default="")
    ap.add_argument("--opposite-of", type=float, default=None,
                    help="yaw of the other side pose; this pose must turn the other way")
    args = ap.parse_args()

    if args.baseline:
        base = tuple(float(v) for v in args.baseline.split())
    else:
        # Typical straight-on values until the centre pose gives real ones.
        base = (0.0, 0.55)

    cap = cv2.VideoCapture(args.device, cv2.CAP_V4L2)
    if not cap.isOpened():
        print(f"posecheck: cannot open {args.device}", file=sys.stderr)
        return 1
    detector = None
    held = 0
    previous = None
    deadline = time.time() + TIMEOUT_S
    try:
        while time.time() < deadline:
            ok, frame = cap.read()
            if not ok:
                continue
            # Strobing IR cameras light only every second frame: use the
            # brighter frame of each pair, skip the dark one.
            if previous is None:
                previous = frame
                continue
            if float(frame.mean()) < float(previous.mean()):
                frame = previous
            previous = None
            if frame.ndim == 2:
                frame = cv2.cvtColor(frame, cv2.COLOR_GRAY2BGR)
            h, w = frame.shape[:2]
            if detector is None:
                detector = cv2.FaceDetectorYN.create(args.model, "", (w, h), DETECT_SCORE)
            _, faces = detector.detect(frame)
            if faces is None or len(faces) != 1:
                held = 0
                print("\r  " + ("No face found     " if faces is None else "One face only, please"),
                      end="", file=sys.stderr, flush=True)
                continue
            yaw, pitch = pose_of(faces[0])
            if args.pose == "centre" and not args.baseline:
                # The centre pose sets the baseline, so accept any steady face.
                good = True
            else:
                good = matches(args.pose, yaw, pitch, base)
                if good and args.pose in ("left", "right") and args.opposite_of is not None:
                    # Left and right must turn in opposite directions.
                    good = (yaw - base[0]) * (args.opposite_of - base[0]) < 0
            held = held + 1 if good else 0
            bar = "#" * held + "." * (HOLD_FRAMES - held)
            print(f"\r  [{bar}] yaw {yaw - base[0]:+.2f} pitch {pitch - base[1]:+.2f}  ",
                  end="", file=sys.stderr, flush=True)
            if held >= HOLD_FRAMES:
                print(file=sys.stderr)
                print(f"{yaw:.4f} {pitch:.4f}")
                return 0
    finally:
        cap.release()
    print("\n  Time out.", file=sys.stderr)
    return 1


if __name__ == "__main__":
    sys.exit(main())
