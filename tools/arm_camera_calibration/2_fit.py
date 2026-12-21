import json
import sys

sys.path.insert(0, "src")
from pathlib import Path

import cv2
import numpy as np
from scipy.optimize import least_squares

S = str(Path(__file__).with_name("data")) + "/"
Path(S).mkdir(exist_ok=True)
D = json.loads(Path(S + "data.json").read_text())
M = np.load("calib.npy")
inv = np.linalg.inv(M)
SQ = 40.4
PX = 100  # warped px per square (SIZE 800 / 8)


def board_to_img(b):
    u = b[0] / SQ * PX
    v = 800 - b[1] / SQ * PX
    return cv2.perspectiveTransform(np.float32([[[u, v]]]), inv)[0, 0]


def local_scale(b):  # image px per board mm at board point b
    p0 = board_to_img(b)
    px = board_to_img(b + [1, 0])
    py = board_to_img(b + [0, 1])
    a = px - p0
    c = py - p0
    return np.sqrt(abs(a[0] * c[1] - a[1] * c[0]))


nad = np.array([272.4, 163.5])
for lvl in ["hi", "lo"]:
    ks = []
    for d in D:
        m = d[lvl]
        if not m:
            continue
        s = np.array(m["board"])
        k = m["side"] / (25 * local_scale(s))
        ks.append(k)
        d[lvl + "_k"] = float(k)
        d[lvl + "_P"] = (nad + (s - nad) / k).tolist()
    print(
        lvl,
        f"k from marker size: median {np.median(ks):.3f}  range {min(ks):.3f}-{max(ks):.3f}",
    )
Path(S + "data_k.json").write_text(json.dumps(D))


# kinematic fit on true marker positions, L1 free
def angles(p, ts, te):
    x1 = (ts - 307) / 100
    x2 = (te - 307) / 100
    t1 = p[4] + p[5] * x1 + p[6] * x1**2
    t2 = p[7] + p[8] * x2 + p[9] * x2**2
    return np.radians(t1), np.radians(t1 + t2)


for lvl in ["hi", "lo"]:
    rows = [d for d in D if d[lvl]]
    ts = np.array([d["ts"] for d in rows], float)
    te = np.array([d["te"] for d in rows], float)
    P = np.array([d[lvl + "_P"] for d in rows])

    def f(p, ts=ts, te=te, P=P):
        t1, t12 = angles(p, ts, te)
        return (
            np.stack(
                [
                    p[0] + p[2] * np.cos(t1) + p[3] * np.cos(t12),
                    p[1] + p[2] * np.sin(t1) + p[3] * np.sin(t12),
                ],
                -1,
            )
            - P
        ).ravel()

    sol = least_squares(f, [-50, -50, 260, 260, 82, 37, 0, -98, 40, 0])
    r = np.linalg.norm(sol.fun.reshape(-1, 2), axis=1)
    print(
        lvl,
        "base ({:.1f},{:.1f})  L1={:.1f}  r_marker={:.1f}  rms {:.1f}".format(
            *sol.x[:4], np.sqrt((r**2).mean())
        ),
    )
