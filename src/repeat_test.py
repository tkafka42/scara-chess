"""Camera check: does the arm land on the same spot every time, and does it shake?

Uses the ArUco marker glued on link 2.  It measures only how far the arm lands from
itself, in mm, so it needs no board calibration and no hand marks.  mm come from the
printed marker size (25 mm), measured at the marker's own height.

  python src/repeat_test.py                  test a1, coming from h8, a8, h1, e4 and park
  python src/repeat_test.py --square d4 --rounds 5
"""

import argparse
import time

import chess
import cv2
import numpy as np

import arm
import camera
import robot_link as link

MARKER_MM = 25.0
MARKER_ID = 0
FROM = ["h8", "a8", "h1", "e4", "park"]
WATCH_S = 3.0  # how long to film the arm after it arrives

detector = cv2.aruco.ArucoDetector(
    cv2.aruco.getPredefinedDictionary(cv2.aruco.DICT_4X4_50),
    cv2.aruco.DetectorParameters(),
)


class Abort(Exception):
    pass


def find_marker(frame):
    """(centre px, mm per px) of the marker, or None."""
    corners, ids, _ = detector.detectMarkers(frame)
    if ids is None:
        return None
    for c, i in zip(corners, ids.flatten()):
        if i == MARKER_ID:
            pts = c[0]
            side = np.mean(
                [np.linalg.norm(pts[k] - pts[(k + 1) % 4]) for k in range(4)]
            )
            return pts.mean(axis=0), MARKER_MM / side
    return None


def watch(cap, label):
    """Film the arm for WATCH_S seconds: list of (seconds, centre px), plus mm per px."""
    track, scales = [], []
    start = time.monotonic()
    while time.monotonic() - start < WATCH_S:
        frame = camera.grab(cap)
        hit = find_marker(frame)
        if hit is not None:
            track.append((time.monotonic() - start, hit[0]))
            scales.append(hit[1])
            cv2.circle(frame, tuple(int(v) for v in hit[0]), 6, (0, 0, 255), 2)
        cv2.putText(frame, label, (20, 40), cv2.FONT_HERSHEY_SIMPLEX, 1, (0, 255, 0), 2)
        cv2.imshow("repeat test (q = stop)", frame)
        if cv2.waitKey(1) & 0xFF == ord("q"):
            raise Abort
    return track, (np.median(scales) if scales else None)


def go(name):
    if name == "park":
        arm.park()
    else:
        arm.go_to(chess.parse_square(name))


def main():
    parser = argparse.ArgumentParser(description="arm repeatability + shake test")
    parser.add_argument("--square", default="a1")
    parser.add_argument(
        "--rounds", type=int, default=2, help="how often each direction"
    )
    parser.add_argument("--port", default=link.SERIAL_PORT)
    parser.add_argument("--index", type=int, default=None, help="camera number")
    args = parser.parse_args()

    cap = camera.open_camera(args.index)
    link.DRY_RUN = False
    link.connect(args.port)
    arrivals = []  # (from, final px, mm/px, shake mm, drift mm)
    try:
        print(
            "Marker on link 2 must be visible to the camera.  Board can stay as it is."
        )
        input("Enter to start: ")
        arm.wake()
        arm.set_z(arm.Z_TRAVEL_MM)
        for r in range(args.rounds):
            for start in FROM:
                if start == args.square:
                    continue
                go(start)
                arm.pause(0.5)
                go(args.square)
                ticks = (arm.current_ticks("shoulder"), arm.current_ticks("elbow"))
                label = f"{start} -> {args.square}  (round {r + 1})"
                track, mm_px = watch(cap, label)
                if len(track) < 5 or mm_px is None:
                    print(f"  {label}: marker not seen, skipped")
                    continue
                pts = np.array([p for _, p in track])
                late = pts[[t > WATCH_S / 2 for t, _ in track]]
                final = late.mean(axis=0) if len(late) else pts[-1]
                shake = np.ptp(late, axis=0).max() * mm_px if len(late) > 1 else 0.0
                drift = np.linalg.norm(final - pts[0]) * mm_px
                arrivals.append((start, final, mm_px, shake, drift))
                print(
                    f"  {label}: ticks {ticks}  shaking {shake:4.1f} mm  "
                    f"moved {drift:4.1f} mm after arriving"
                )
    except Abort:
        print("stopped")
    finally:
        try:
            arm.park()
        finally:
            arm.relax()
            cap.release()
            cv2.destroyAllWindows()

    if len(arrivals) < 2:
        print("not enough data (marker not seen?)")
        return
    mm_px = np.median([a[2] for a in arrivals])
    finals = np.array([a[1] for a in arrivals])
    centre = finals.mean(axis=0)
    print(f"\n=== {args.square}: where it stopped, relative to the average spot ===")
    for start, final, _, _, _ in arrivals:
        dx, dy = (final - centre) * mm_px
        print(
            f"  from {start:5s}: {np.hypot(dx, dy):4.1f} mm off  (x {dx:+5.1f}, y {dy:+5.1f})"
        )
    spread = max(np.linalg.norm(f - g) for f in finals for g in finals) * mm_px
    shake = max(a[3] for a in arrivals)
    drift = max(a[4] for a in arrivals)
    print(f"\n  worst distance between two arrivals: {spread:.1f} mm")
    print(f"  worst shaking while holding still:   {shake:.1f} mm")
    print(f"  worst creeping after arriving:       {drift:.1f} mm")
    print("\nverdict:")
    if spread <= 3 and shake <= 1.5:
        print("  repeatable.  Hand marks will make it hit every time.")
    if shake > 1.5:
        print("  it shakes while holding: servo power (voltage dip) or servo hunting.")
    if drift > 3:
        print(
            "  it keeps moving after arriving: slow servos, or power sagging under load."
        )
    if spread > 3:
        print("  it stops in different places: power, horn slip, or servo deadband.")
        print(
            "  If 'from' groups land together but apart from other groups -> direction play."
        )


if __name__ == "__main__":
    main()
