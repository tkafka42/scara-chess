"""Arm + parallax model fitted to the step-2 data (shared by steps 3 and 4, no hardware)."""

import json
import sys

sys.path.insert(0, "src")
from pathlib import Path

import cv2
import numpy as np
from scipy.optimize import least_squares

S = str(Path(__file__).with_name("data")) + "/"
Path(S).mkdir(exist_ok=True)
D = json.loads(Path(S + "data_k.json").read_text())
M = np.load("calib.npy")
inv = np.linalg.inv(M)
NAD = np.array([272.4, 163.5])
SQ = 40.4


def board_to_img(b):
    return cv2.perspectiveTransform(
        np.float32([[[b[0] / SQ * 100, 800 - b[1] / SQ * 100]]]), inv
    )[0, 0]


def local_scale(b):
    p0 = board_to_img(b)
    a = board_to_img(b + np.array([1, 0])) - p0
    c = board_to_img(b + np.array([0, 1])) - p0
    return np.sqrt(abs(a[0] * c[1] - a[1] * c[0]))


def angles(p, ts, te):
    x1 = (ts - 307) / 100
    x2 = (te - 307) / 100
    t1 = p[4] + p[5] * x1 + p[6] * x1**2
    t2 = p[7] + p[8] * x2 + p[9] * x2**2
    return np.radians(t1), np.radians(t1 + t2)


def fk(p, ts, te):
    t1, t12 = angles(p, ts, te)
    return np.stack(
        [
            p[0] + p[2] * np.cos(t1) + p[3] * np.cos(t12),
            p[1] + p[2] * np.sin(t1) + p[3] * np.sin(t12),
        ],
        -1,
    )


rows = [d for d in D if d["lo"]]
ts = np.array([d["ts"] for d in rows], float)
te = np.array([d["te"] for d in rows], float)
P = np.array([d["lo_P"] for d in rows])
p = least_squares(
    lambda p: (fk(p, ts, te) - P).ravel(), [-50, -50, 260, 260, 82, 37, 0, -98, 40, 0]
).x


def centre(name):
    return np.array(
        [20.2 + 40.4 * "abcdefgh".index(name[0]), 20.2 + 40.4 * (int(name[1]) - 1)]
    )


def model_inverse(target, guess):
    return least_squares(lambda t: fk(p, t[0], t[1]) - target, np.array(guess, float)).x


def J(t):
    e = 1.0
    f0 = fk(p, t[0], t[1])
    return np.stack(
        [(fk(p, t[0] + e, t[1]) - f0) / e, (fk(p, t[0], t[1] + e) - f0) / e], -1
    )
