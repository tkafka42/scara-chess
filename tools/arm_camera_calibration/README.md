# Arm calibration with the camera

How all 64 squares in `src/square_ticks.json` were found. These are one-off scripts: they ran once
on my robot and are kept so the method is documented. Run them from the repo root, board empty,
ArUco marker (`docs/aruco_marker_print.pdf`, 25 mm) glued on top of the end of link 2.

The problem: the camera sees the marker, which sits about 20 cm above the board, not the gripper.
Seen from the camera, a high point lands somewhere else on the board than the point below it
(parallax). The scripts take that out.

| Step | Script | What it does |
|---|---|---|
| 1 | `1_collect.py` | drives to 32 spread-out positions, measures the marker at travel and pick height |
| 2 | `2_fit.py` | parallax from the marker's size in the picture, then fits the arm geometry |
| 3 | `3_calibrate_squares.py` | every square: model guess, then camera closed loop until within 2 mm |
| 4 | `4_apply_offset.py c3 f6` | marker ≠ gripper centre: nudge 2 squares by eye first (`src/fine_tune.py c3 f6`), this finds the offset and recomputes all squares |

Notes:
- `NAD` in steps 2 and 3 is the point on the board straight below the camera (mm, from the a1
  corner). I got it from how the marker moves when Z goes up and down. If the camera moves, it
  changes.
- Result on my robot: 54 of 64 squares measured within 2 mm by the camera, the rest filled in from
  their neighbours; the check on b7 and g2 by eye was almost perfect.
- Needs `scipy` (in `requirements.txt`).
