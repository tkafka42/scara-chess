import json
import sys

sys.path.insert(0, "src")
from pathlib import Path

import chess
import numpy as np

import arm
import camera
import repeat_test as r
import robot_link as link

S = str(Path(__file__).with_name("data")) + "/"
Path(S).mkdir(exist_ok=True)
M = np.load("calib.npy")
cap = camera.open_camera(None)
link.DRY_RUN = False
link.connect(link.SERIAL_PORT)


def meas():
    arm.pause(0.8)
    pts = []
    sides = []
    for _ in range(6):
        f = camera.grab(cap)
        h = r.find_marker(f)
        if h is not None:
            pts.append(h[0])
            sides.append(25 / h[1])
    if len(pts) < 3:
        return None
    p = np.median(pts, 0)
    return {
        "px": p.tolist(),
        "board": list(map(float, camera.board_mm(M, p, 40.4))),
        "side": float(np.median(sides)),
    }


rng = np.random.default_rng(1)
squares = [f + r_ for f in "abcdefgh" for r_ in "12345678"]
pick = [
    s for i, s in enumerate(squares) if (("abcdefgh".index(s[0]) + int(s[1])) % 2 == 0)
]  # 32 squares, checker pattern
data = []
try:
    arm.wake()
    arm.set_z(arm.Z_TRAVEL_MM)
    for k, sq in enumerate(pick):
        ts, te = arm.model_ticks(chess.parse_square(sq))
        ts += int(rng.integers(-8, 9))
        te += int(rng.integers(-8, 9))
        arm.move_smooth(
            {
                "shoulder": arm.servo.ticks_to_servo_angle("shoulder", ts),
                "elbow": arm.servo.ticks_to_servo_angle("elbow", te),
            }
        )
        ts, te = arm.current_ticks("shoulder"), arm.current_ticks("elbow")
        hi = meas()
        arm.set_z(arm.Z_PICK_MM)
        lo = meas()
        arm.set_z(arm.Z_TRAVEL_MM)
        data.append({"sq": sq, "ts": ts, "te": te, "hi": hi, "lo": lo})
        print(
            k,
            sq,
            ts,
            te,
            "hi",
            None if hi is None else np.round(hi["board"], 1),
            "lo",
            None if lo is None else np.round(lo["board"], 1),
            flush=True,
        )
        Path(S + "data.json").write_text(json.dumps(data))
finally:
    try:
        arm.park()
    finally:
        arm.relax()
        cap.release()
