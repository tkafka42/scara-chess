"""Step 4: the camera sees the marker, not the gripper.  Use squares you nudged dead centre by eye
(fine_tune.py) to find the marker offset on link 2, then recompute all 64 squares with it.

  python tools/arm_camera_calibration/4_apply_offset.py c3 f6
"""

import json
import sys
from pathlib import Path

import numpy as np

HERE = Path(__file__).parent
sys.path.insert(0, "src")
sys.path.insert(0, str(HERE))

import chess
from model import angles, centre, fk, model_inverse, p

import arm

tuned = json.loads(
    Path("src/square_ticks.json").read_text()
)  # contains your fine_tune.py squares
camera = json.loads(
    Path(HERE / "data" / "result.json").read_text()
)  # what step 3 measured


def rot(t):
    return np.array([[np.cos(t), -np.sin(t)], [np.sin(t), np.cos(t)]])


A, d = [], []
for name in sys.argv[1:]:
    t = (float(tuned[name]["shoulder"]), float(tuned[name]["elbow"]))
    _, t12 = angles(p, *t)
    A.append(rot(t12))
    d.append(fk(p, *t) - centre(name))
q, *_ = np.linalg.lstsq(np.vstack(A), np.concatenate(d), rcond=None)
print("marker offset from the gripper centre (along link 2, sideways) mm:", q.round(1))

out = {}
for name in camera:
    base = model_inverse(centre(name), arm.model_ticks(chess.parse_square(name)))
    delta = np.array([camera[name]["shoulder"], camera[name]["elbow"]]) - base
    t = base.copy()
    for _ in range(5):
        _, t12 = angles(p, *t)
        t = model_inverse(centre(name) + rot(t12) @ q, t)
    new = np.round(t + delta).astype(int)
    out[name] = {"shoulder": int(new[0]), "elbow": int(new[1])}
for name in sys.argv[1:]:
    out[name] = {k: tuned[name][k] for k in ("shoulder", "elbow")}  # keep your own
Path("src/square_ticks.json").write_text(
    json.dumps(dict(sorted(out.items())), indent=1) + "\n"
)
print(f"wrote {len(out)} squares to src/square_ticks.json")
