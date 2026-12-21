from pathlib import Path

"""Step 3: every square: model guess, then camera closed loop until within 2 mm."""

import json
import shutil
import sys

sys.path.insert(0, "src")
sys.path.insert(0, str(__import__("pathlib").Path(__file__).parent))

import chess
import numpy as np
from model import NAD, SQ, J, M, S, centre, local_scale, model_inverse

import arm
import camera
import repeat_test as r
import robot_link as link

cap = camera.open_camera(None)


def measure():
    arm.pause(0.8)
    pts = []
    for _ in range(8):
        f = camera.grab(cap)
        h = r.find_marker(f)
        if h is None:
            continue
        s = np.array(camera.board_mm(M, h[0], SQ), float)
        k = (25 / h[1]) / (25 * local_scale(s))
        pts.append(NAD + (s - NAD) / k)
    return np.median(pts, 0) if len(pts) >= 4 else None


def goto(t):
    arm.set_z(arm.Z_TRAVEL_MM)
    arm.move_smooth(
        {
            "shoulder": arm.servo.ticks_to_servo_angle("shoulder", int(t[0])),
            "elbow": arm.servo.ticks_to_servo_angle("elbow", int(t[1])),
        }
    )
    arm.set_z(arm.Z_PICK_MM)


shutil.copy("src/square_ticks.json", S + "square_ticks.before.json")
link.DRY_RUN = False
link.connect(link.SERIAL_PORT)
result = {}
report = []
order = [
    f + str(rk) for rk in range(1, 9) for f in ("abcdefgh" if rk % 2 else "hgfedcba")
]
try:
    arm.wake()
    arm.set_z(arm.Z_TRAVEL_MM)
    for name in order:
        tgt = centre(name)
        g = arm.model_ticks(chess.parse_square(name))
        t = np.round(model_inverse(tgt, g)).astype(int)
        err = None
        how = "model"
        for it in range(4):
            goto(t)
            m = measure()
            if m is None:
                break
            e = tgt - m
            err = float(np.linalg.norm(e))
            how = "camera"
            if err < 2.0:
                break
            d = np.linalg.solve(J(t), e) * 0.9
            d = np.clip(d, -25, 25)
            step = np.round(d).astype(int)
            if not step.any():
                break
            t = t + step
        result[name] = {"shoulder": int(t[0]), "elbow": int(t[1]), "auto": True}
        report.append((name, how, err))
        print(
            name,
            int(t[0]),
            int(t[1]),
            how,
            "" if err is None else f"{err:.1f} mm",
            flush=True,
        )
        Path(S + "result.json").write_text(json.dumps(result, indent=1))
finally:
    try:
        arm.park()
    finally:
        arm.relax()
        cap.release()
