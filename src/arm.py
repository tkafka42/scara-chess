import json
import math
import time
from pathlib import Path

import chess

import kinematics as kin
import robot_link as link
import servo_settings as servo
from move_planner import BOX, RESERVE

BOX_XY = (45.0, 5.0)
RESERVE_XY = (5.0, 45.0)

Z_REST_MM = 2.0
Z_PICK_MM = 10.0
Z_TRAVEL_MM = 72.0  # 76 is the mechanical top: keep 4 mm off it so the Z servo never presses on the stop
GRIPPER_OPEN = 108.0
GRIPPER_CLOSED = 7.0
PARK_SHOULDER = 160.0
PARK_ELBOW = 40.0

STEP_DEG = 1.0  # max 1 deg per step: about 1/3 of the old speed, so carried pieces are not flung off
STEP_S = 0.03
GRIP_WAIT_S = 0.4
SETTLE_S = 0.4  # let the arm stop swinging before going down
# Servo gears have play (backlash) and a dead band: the same ticks give a different spot depending on the side the
# servo comes from.  Shoulder and elbow therefore always do their LAST approach from below (ticks increasing):
# coming from above they first go BACKLASH_TICKS past the target, then back up to it.  Same spot every time.
BACKLASH_JOINTS = ("shoulder", "elbow")
BACKLASH_TICKS = 6
BACKLASH_S = 0.15

SQUARE_TICKS_FILE = Path(__file__).with_name("square_ticks.json")

positions = {joint: None for joint in servo.SERVOS}


def load_square_ticks():
    if not SQUARE_TICKS_FILE.exists():
        return {}
    return json.loads(SQUARE_TICKS_FILE.read_text())


def save_square_ticks():
    text = json.dumps(dict(sorted(square_ticks.items())), indent=1)
    SQUARE_TICKS_FILE.write_text(text + "\n")


square_ticks = load_square_ticks()

# box (captured pieces) and reserve (spare queen): ticks set by eye with fine_tune.py
SPOT_TICKS_FILE = Path(__file__).with_name("spot_ticks.json")
spot_ticks = json.loads(SPOT_TICKS_FILE.read_text()) if SPOT_TICKS_FILE.exists() else {}


def save_spot_ticks():
    SPOT_TICKS_FILE.write_text(json.dumps(spot_ticks, indent=1) + "\n")


def pause(seconds):
    if not link.DRY_RUN:
        time.sleep(seconds)


def location_name(location):
    if location in (BOX, RESERVE):
        return location
    return chess.square_name(location)


def location_to_xy(location):
    if location == BOX:
        return BOX_XY
    if location == RESERVE:
        return RESERVE_XY
    file = chess.square_file(location)
    rank = chess.square_rank(location)
    return kin.square_to_xy(file, rank)


def location_to_servo_angles(location):
    if location in (BOX, RESERVE) and location in spot_ticks:
        marked = spot_ticks[location]
        return (
            servo.ticks_to_servo_angle("shoulder", marked["shoulder"]),
            servo.ticks_to_servo_angle("elbow", marked["elbow"]),
        )
    if location not in (BOX, RESERVE):
        marked = square_ticks.get(chess.square_name(location))
        if marked:
            return (
                servo.ticks_to_servo_angle("shoulder", marked["shoulder"]),
                servo.ticks_to_servo_angle("elbow", marked["elbow"]),
            )
    x, y = location_to_xy(location)
    theta1, theta2 = kin.inverse_kinematics(x, y)
    shoulder = servo.joint_to_servo_angle("shoulder", theta1)
    elbow = servo.joint_to_servo_angle("elbow", theta2)
    if location not in (BOX, RESERVE):
        d_s, d_e = mark_correction(location)
        shoulder += d_s / servo.SERVOS["shoulder"]["ticks_per_deg"]
        elbow += d_e / servo.SERVOS["elbow"]["ticks_per_deg"]
    return shoulder, elbow


def model_ticks(location):
    """Ticks the plain model (kinematics + servo fit) gives for a square."""
    theta1, theta2 = kin.inverse_kinematics(*location_to_xy(location))
    return (
        servo.servo_angle_to_ticks(
            "shoulder", servo.joint_to_servo_angle("shoulder", theta1)
        ),
        servo.servo_angle_to_ticks(
            "elbow", servo.joint_to_servo_angle("elbow", theta2)
        ),
    )


def mark_correction(location):
    """Unmarked square: the model's error at the marked squares, blended by distance (closer marks count more).
    Marked squares are exact; their neighbours inherit their correction smoothly."""
    if not square_ticks:
        return 0.0, 0.0
    f0, r0 = chess.square_file(location), chess.square_rank(location)
    total_w = sum_s = sum_e = 0.0
    for name, ticks in square_ticks.items():
        sq = chess.parse_square(name)
        dist2 = (chess.square_file(sq) - f0) ** 2 + (chess.square_rank(sq) - r0) ** 2
        model_s, model_e = model_ticks(sq)
        w = 1.0 / dist2**1.5
        total_w += w
        sum_s += w * (ticks["shoulder"] - model_s)
        sum_e += w * (ticks["elbow"] - model_e)
    return sum_s / total_w, sum_e / total_w


def check_angle(joint, angle, use_limits):
    if use_limits:
        servo.check_limits(joint, angle)
    servo.servo_angle_to_ticks(joint, angle)


def set_servo(joint, angle):
    ticks = servo.servo_angle_to_ticks(joint, angle)
    link.send_servo(servo.SERVOS[joint]["channel"], ticks)
    positions[joint] = angle


def current_ticks(joint):
    if positions[joint] is None:
        return None
    return servo.servo_angle_to_ticks(joint, positions[joint])


def approach(targets):
    """Final move to the targets; backlash joints arrive from below (see BACKLASH_TICKS)."""
    under = {}
    for joint, angle in targets.items():
        if joint not in BACKLASH_JOINTS or positions[joint] is None:
            continue
        target = servo.servo_angle_to_ticks(joint, angle)
        if current_ticks(joint) >= target:
            low = max(target - BACKLASH_TICKS, servo.TICKS_MIN)
            under[joint] = servo.ticks_to_servo_angle(joint, low)
    if under:
        for joint, angle in under.items():
            set_servo(joint, angle)
        pause(BACKLASH_S)
    for joint, angle in targets.items():
        set_servo(joint, angle)


def nudge_ticks(joint, delta):
    ticks = current_ticks(joint) + delta
    approach({joint: servo.ticks_to_servo_angle(joint, ticks)})


def move_smooth(targets, use_limits=True):
    for joint, angle in targets.items():
        check_angle(joint, angle, use_limits)

    for joint in targets:
        if positions[joint] is None:
            raise RuntimeError(f"{joint} position unknown, call wake() first")

    start = {joint: positions[joint] for joint in targets}
    distance = max(abs(targets[j] - start[j]) for j in targets)
    steps = math.ceil(distance / STEP_DEG)

    for step in range(1, steps + 1):
        fraction = (1 - math.cos(math.pi * step / steps)) / 2
        for joint, angle in targets.items():
            set_servo(joint, start[joint] + (angle - start[joint]) * fraction)
        if step < steps:
            pause(STEP_S)

    approach(targets)


def move_joint(joint, angle, use_limits=True):
    move_smooth({joint: angle}, use_limits)


def set_z(height_mm):
    move_joint("z", servo.joint_to_servo_angle("z", height_mm))
    pause(SETTLE_S)


def set_gripper(angle):
    move_joint("gripper", servo.joint_to_servo_angle("gripper", angle))
    pause(GRIP_WAIT_S)


def go_to(location):
    shoulder, elbow = location_to_servo_angles(location)
    move_smooth({"shoulder": shoulder, "elbow": elbow})
    pause(SETTLE_S)


def pick_and_place(from_location, to_location):
    print(f"arm: {location_name(from_location)} -> {location_name(to_location)}")
    location_to_servo_angles(from_location)
    location_to_servo_angles(to_location)

    set_gripper(GRIPPER_OPEN)
    set_z(Z_TRAVEL_MM)
    go_to(from_location)
    set_z(Z_PICK_MM)
    set_gripper(GRIPPER_CLOSED)
    set_z(Z_TRAVEL_MM)
    go_to(to_location)
    if to_location != BOX:  # into the box it is just dropped from above
        set_z(Z_PICK_MM)
    set_gripper(GRIPPER_OPEN)
    set_z(Z_TRAVEL_MM)


def wake():
    set_servo("z", servo.joint_to_servo_angle("z", Z_REST_MM))
    set_servo("shoulder", PARK_SHOULDER)
    set_servo("elbow", PARK_ELBOW)
    set_servo("gripper", servo.joint_to_servo_angle("gripper", GRIPPER_OPEN))
    pause(GRIP_WAIT_S)


def park():
    set_z(Z_TRAVEL_MM)
    move_smooth({"shoulder": PARK_SHOULDER, "elbow": PARK_ELBOW})


def relax():
    try:
        if positions["z"] is not None:
            set_z(Z_REST_MM)
        link.off()
    except link.RobotError as error:
        print(f"could not relax the servos: {error}")
    for joint in positions:
        positions[joint] = None


if __name__ == "__main__":
    import sys

    link.DRY_RUN = "--robot" not in sys.argv
    link.connect()
    try:
        if not link.DRY_RUN:
            input("Z at the bottom, arm at the park position by hand, then Enter: ")
        wake()
        park()
        pick_and_place(chess.E2, chess.E4)
        pick_and_place(chess.D5, BOX)
        pick_and_place(RESERVE, chess.A8)
        park()
        print("ok")
    finally:
        if not link.DRY_RUN:
            relax()
        link.close()
