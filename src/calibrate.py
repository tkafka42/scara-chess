import argparse
import math

import chess

import arm
import kinematics as kin
import robot_link as link
import servo_settings as servo
from move_planner import BOX, RESERVE

JOINTS = ["shoulder", "elbow", "z", "gripper"]

START_POSES = {
    "z": ("Hold the carriage in the middle of its travel.", 25.0),
    "shoulder": ("Turn link 1 parallel to the a-file edge of the board.", 90.0),
    "elbow": ("Turn link 2 to a right angle to link 1, towards the h-file.", -90.0),
    "gripper": ("Open the gripper about halfway.", 90.0),
}

ARM_NAMES = [
    "BOX_XY",
    "RESERVE_XY",
    "Z_REST_MM",
    "Z_PICK_MM",
    "Z_TRAVEL_MM",
    "GRIPPER_OPEN",
    "GRIPPER_CLOSED",
    "PARK_SHOULDER",
    "PARK_ELBOW",
]

HELP = """
  start z         first pulse for a joint: you hold it in a known pose, then Enter
                  order: start z, start shoulder, start elbow, start gripper
  1 2 3 4         pick joint: shoulder, elbow, z, gripper
  w / s           current joint + / - step ticks (ww = 2 steps, w10 = 10 steps)
  t 290           current joint slowly to 290 ticks
  ref             shoulder/elbow is in its start pose now (parallel / right angle): set offset
  step 2          step in ticks (1 tick is about 0.44 deg)

  Z axis (ruler, measured from the lowest point of the carriage):
  zmark 30        the carriage is 30 mm above its lowest point now (two marks, far apart)
  rest            save the current z as Z_REST_MM (servos go limp there)
  pick / travel   save the current z as Z_PICK_MM / Z_TRAVEL_MM
  up / down       z to Z_TRAVEL_MM / Z_PICK_MM

  Shoulder + elbow:
  go a1           arm to a square ('go box', 'go reserve', 'go park'), z up first
                  a marked square goes to its marked ticks
  mark            gripper is dead centre over the square of the last 'go': saved at once
                  to square_ticks.json, the robot uses it for that square; every mark
                  refits both joints (least squares) for the unmarked squares
  unmark          forget the mark of the last 'go' square
  marks           list the marked squares and how far each is from the fit

  min / max       save the current position as min / max of the joint
  opened / closed save the gripper position as open / closed
  box / reserve   save the arm position as BOX_XY / RESERVE_XY
  parkhere        save the arm position as the park position
  info            ticks, angle and position of everything
  show            print every value to copy into the code
  q               z down to rest (only if 'rest' was saved), servos limp, quit
"""


def fmt(value, digits=1):
    return "?" if value is None else f"{value:.{digits}f}"


def need(joint):
    if arm.positions[joint] is None:
        raise ValueError(f"{joint} not started, use 'start {joint}'")


def nudge_count(word):
    if not word or word[0] not in "ws":
        return 0
    rest = word.lstrip(word[0])
    if rest == "":
        return len(word)
    if rest.isdigit() and len(word) - len(rest) == 1:
        return int(rest)
    return 0


def need_height(state, word):
    if word not in state["saved_z"]:
        raise ValueError(f"save the {word} height first: move z there, then '{word}'")


def current_xy():
    need("shoulder")
    need("elbow")
    theta1 = servo.servo_to_joint_angle("shoulder", arm.positions["shoulder"])
    theta2 = servo.servo_to_joint_angle("elbow", arm.positions["elbow"])
    return kin.forward_kinematics(theta1, theta2)


def parse_location(name):
    if name == "box":
        return BOX
    if name == "reserve":
        return RESERVE
    if name not in chess.SQUARE_NAMES:
        raise ValueError(f"unknown square: {name}")
    return chess.parse_square(name)


def apply_fit(joint, points, measured):
    (ideal1, ticks1), (ideal2, ticks2) = points[-2:]
    if abs(ideal2 - ideal1) < 5:
        raise ValueError("the two points are too close together")
    keep = {j: arm.current_ticks(j) for j in arm.positions}
    offset, ticks_per_deg = servo.fit_two_points(ideal1, ticks1, ideal2, ticks2)
    servo.SERVOS[joint]["offset"] = round(offset, 2)
    servo.SERVOS[joint]["ticks_per_deg"] = round(ticks_per_deg, 4)
    measured.add(joint)
    for j, ticks in keep.items():
        if ticks is not None:
            arm.positions[j] = servo.ticks_to_servo_angle(j, ticks)
    print(f"{joint}: offset {offset:.2f} deg, {ticks_per_deg:.4f} ticks per deg")
    if joint == "z":
        ticks_per_mm = ticks_per_deg * 180 / (math.pi * servo.GEAR_RADIUS_MM)
        print(
            f"z: {ticks_per_mm:.3f} ticks per mm = {1 / abs(ticks_per_mm):.3f} mm per tick"
        )


def fit_arm(measured):
    points = {"shoulder": [], "elbow": []}
    for name, ticks in arm.square_ticks.items():
        theta1, theta2 = kin.inverse_kinematics(
            *arm.location_to_xy(chess.parse_square(name))
        )
        points["shoulder"].append((theta1, ticks["shoulder"]))
        points["elbow"].append((theta2 + 180, ticks["elbow"]))
    for joint, joint_points in points.items():
        ideals = [i for i, _ in joint_points]
        if len(joint_points) < 2 or max(ideals) - min(ideals) < 20:
            print(f"{joint}: mark squares further apart to fit it (a1, h1, h8 ...)")
            continue
        keep = {j: arm.current_ticks(j) for j in arm.positions}
        offset, ticks_per_deg = servo.fit_points(joint_points)
        servo.SERVOS[joint]["offset"] = round(offset, 2)
        servo.SERVOS[joint]["ticks_per_deg"] = round(ticks_per_deg, 4)
        measured.add(joint)
        for j, ticks in keep.items():
            if ticks is not None:
                arm.positions[j] = servo.ticks_to_servo_angle(j, ticks)
        worst = max(abs(t - fitted_ticks(joint, i)) for i, t in joint_points)
        print(
            f"{joint}: offset {offset:.2f} deg, {ticks_per_deg:.4f} ticks per deg, "
            f"{len(joint_points)} squares, worst {worst:.1f} ticks off the fit"
        )


def fitted_ticks(joint, ideal):
    settings = servo.SERVOS[joint]
    return (
        servo.TICKS_CENTER
        + (ideal + settings["offset"] - 90) * settings["ticks_per_deg"]
    )


def list_marks():
    if not arm.square_ticks:
        print("no squares marked yet")
        return
    for name, ticks in sorted(arm.square_ticks.items()):
        theta1, theta2 = kin.inverse_kinematics(
            *arm.location_to_xy(chess.parse_square(name))
        )
        off_s = ticks["shoulder"] - fitted_ticks("shoulder", theta1)
        off_e = ticks["elbow"] - fitted_ticks("elbow", theta2 + 180)
        print(
            f"  {name}  shoulder {ticks['shoulder']:>3} ({off_s:+.1f})"
            f"  elbow {ticks['elbow']:>3} ({off_e:+.1f})"
        )
    print(f"{len(arm.square_ticks)}/64 squares marked")


def start(joint):
    text, value = START_POSES[joint]
    if joint == "gripper":
        angle = value
    else:
        angle = servo.joint_to_servo_angle(joint, value)
    ticks = servo.servo_angle_to_ticks(joint, angle)
    print(text)
    print(f"The servo snaps to {ticks} ticks, keep holding it lightly.")
    input("Enter when ready: ")
    arm.set_servo(joint, angle)


def print_summary(measured, saved):
    print("\n# servo_settings.py")
    print("SERVOS = {")
    for joint in JOINTS:
        settings = dict(servo.SERVOS[joint])
        settings["offset"] = round(settings["offset"], 2)
        settings["ticks_per_deg"] = round(settings["ticks_per_deg"], 4)
        for word in ("min", "max"):
            if (joint, word) in saved:
                angle = servo.ticks_to_servo_angle(joint, saved[(joint, word)])
                settings[word] = round(angle, 1)
        print(f'    "{joint}": {settings},')
    print("}")
    missing = [j for j in ("z", "shoulder", "elbow") if j not in measured]
    if missing:
        print(f"not measured yet: {', '.join(missing)}")

    print("\n# arm.py")
    for name in ARM_NAMES:
        value = getattr(arm, name)
        if isinstance(value, tuple):
            print(f"{name} = ({value[0]:.1f}, {value[1]:.1f})")
        else:
            print(f"{name} = {value:.1f}")
    print()


def handle(command, state, measured, saved):
    words = command.split()
    word = words[0] if words else ""
    joint = state["joint"]

    if word == "start":
        target = words[1] if len(words) > 1 else joint
        if target not in JOINTS:
            raise ValueError(f"unknown joint: {target}")
        if arm.positions[target] is not None:
            raise ValueError(f"{target} is already started")
        start(target)
        state["joint"] = target
    elif word in ("1", "2", "3", "4"):
        state["joint"] = JOINTS[int(word) - 1]
    elif nudge_count(word):
        need(joint)
        direction = 1 if word[0] == "w" else -1
        delta = direction * state["step"] * nudge_count(word)
        if abs(delta) <= 10:
            arm.nudge_ticks(joint, delta)
        else:
            ticks = arm.current_ticks(joint) + delta
            arm.move_joint(
                joint, servo.ticks_to_servo_angle(joint, ticks), use_limits=False
            )
    elif word == "ref":
        need(joint)
        if joint not in ("shoulder", "elbow"):
            raise ValueError("ref is for shoulder and elbow")
        ideal = START_POSES[joint][1]
        if joint == "elbow":
            ideal += 180
        offset = arm.positions[joint] - ideal
        servo.SERVOS[joint]["offset"] = round(offset, 2)
        print(
            f"{joint}: offset {offset:.2f} deg ({arm.current_ticks(joint)} ticks = start pose)"
        )
    elif word == "t":
        need(joint)
        ticks = int(words[1])
        arm.move_joint(
            joint, servo.ticks_to_servo_angle(joint, ticks), use_limits=False
        )
    elif word == "step":
        state["step"] = max(1, min(10, int(words[1])))
    elif word == "zmark":
        need("z")
        ticks = arm.current_ticks("z")
        state["zpoints"].append((servo.height_to_angle(float(words[1])), ticks))
        print(f"z point {len(state['zpoints'])}: {words[1]} mm at {ticks} ticks")
        if len(state["zpoints"]) >= 2:
            apply_fit("z", state["zpoints"], measured)
    elif word in ("rest", "pick", "travel"):
        need("z")
        if "z" not in measured:
            raise ValueError("measure z with two 'zmark' first")
        state["saved_z"].add(word)
        name = {"rest": "Z_REST_MM", "pick": "Z_PICK_MM", "travel": "Z_TRAVEL_MM"}[word]
        setattr(arm, name, servo.servo_to_joint_angle("z", arm.positions["z"]))
        print(f"{name} = {getattr(arm, name):.1f} mm")
    elif word in ("up", "down"):
        need("z")
        need_height(state, "travel" if word == "up" else "pick")
        arm.set_z(arm.Z_TRAVEL_MM if word == "up" else arm.Z_PICK_MM)
    elif word == "go":
        need("z")
        need("shoulder")
        need("elbow")
        need_height(state, "travel")
        arm.set_z(arm.Z_TRAVEL_MM)
        if words[1] == "park":
            arm.park()
            state["reference"] = None
        else:
            location = parse_location(words[1])
            arm.go_to(location)
            state["reference"] = location
    elif word in ("mark", "unmark"):
        location = state.get("reference")
        if location is None or location in (BOX, RESERVE):
            raise ValueError("use 'go <square>' first")
        name = chess.square_name(location)
        if word == "mark":
            arm.square_ticks[name] = {
                "shoulder": arm.current_ticks("shoulder"),
                "elbow": arm.current_ticks("elbow"),
            }
            print(f"marked {name} ({len(arm.square_ticks)}/64 squares)")
        else:
            if arm.square_ticks.pop(name, None) is None:
                raise ValueError(f"{name} is not marked")
            print(f"unmarked {name}")
        arm.save_square_ticks()
        fit_arm(measured)
    elif word == "marks":
        list_marks()
    elif word in ("min", "max"):
        need(joint)
        saved[(joint, word)] = arm.current_ticks(joint)
        print(f"{joint} {word} at {arm.current_ticks(joint)} ticks")
    elif word in ("opened", "closed"):
        need("gripper")
        name = "GRIPPER_OPEN" if word == "opened" else "GRIPPER_CLOSED"
        angle = servo.servo_to_joint_angle("gripper", arm.positions["gripper"])
        setattr(arm, name, angle)
        print(f"{name} = {angle:.1f}")
    elif word in ("box", "reserve"):
        name = "BOX_XY" if word == "box" else "RESERVE_XY"
        setattr(arm, name, current_xy())
        value = getattr(arm, name)
        print(f"{name} = ({value[0]:.1f}, {value[1]:.1f})")
    elif word == "parkhere":
        need("shoulder")
        need("elbow")
        arm.PARK_SHOULDER = arm.positions["shoulder"]
        arm.PARK_ELBOW = arm.positions["elbow"]
        print("park position saved")
    elif word == "info":
        for j in JOINTS:
            value = None
            if arm.positions[j] is not None:
                value = servo.servo_to_joint_angle(j, arm.positions[j])
            unit = "mm" if j == "z" else "deg"
            ticks = fmt(arm.current_ticks(j), 0)
            print(f"  {j:<8} {ticks:>4} ticks  {fmt(value)} {unit}")
        if arm.positions["shoulder"] is not None and arm.positions["elbow"] is not None:
            x, y = current_xy()
            print(f"  gripper at x {x:.2f} cm, y {y:.2f} cm")
    elif word == "show":
        print_summary(measured, saved)
    elif word in ("help", "?"):
        print(HELP)
    elif word:
        print("unknown command, 'help' lists them")


def main():
    parser = argparse.ArgumentParser(description="calibrate the SCARA arm")
    parser.add_argument("--port", default=link.SERIAL_PORT)
    parser.add_argument("--dry-run", action="store_true")
    args = parser.parse_args()

    link.DRY_RUN = args.dry_run
    link.connect(args.port)
    link.show("Calibrating")
    state = {
        "joint": "z",
        "step": 2,
        "zpoints": [],
        "saved_z": set(),
    }
    measured = {
        j
        for j in JOINTS
        if servo.SERVOS[j]["ticks_per_deg"] != servo.DEFAULT_TICKS_PER_DEG
    }
    if "z" in measured:
        state["saved_z"].update({"rest", "travel"})
    saved = {}
    print(HELP)
    print("All servos are limp. Begin with 'start z'.")

    try:
        while True:
            joint = state["joint"]
            ticks = fmt(arm.current_ticks(joint), 0)
            prompt = f"[{joint} {ticks} ticks, step {state['step']}] > "
            command = input(prompt).strip().lower()
            if command == "q":
                break
            try:
                handle(command, state, measured, saved)
            except (ValueError, IndexError, RuntimeError) as error:
                print(f"error: {error}")
            except link.RobotError as error:
                print(f"error: {error}")
                print(
                    "the ESP32 stopped answering, probably a brownout reset: check the servo power"
                )
                break
    except (KeyboardInterrupt, EOFError):
        print()
    finally:
        print_summary(measured, saved)
        try:
            if "rest" in state["saved_z"]:
                arm.relax()
            else:
                link.off()
        except link.RobotError as error:
            print(f"could not turn the servos off: {error}")
        finally:
            link.close()


if __name__ == "__main__":
    main()
