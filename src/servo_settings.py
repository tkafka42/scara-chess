import math

from kinematics import inverse_kinematics, square_to_xy

PULSE_MIN_US = 500
PULSE_MAX_US = 2500
PWM_FREQUENCY = 50  # Hz
PWM_RESOLUTION = 4096  # steps per period
PERIOD_US = 1_000_000 / PWM_FREQUENCY  # 20 000 us
TICK_US = PERIOD_US / PWM_RESOLUTION  # 4.8828125 us
GEAR_RADIUS_MM = 32
TICKS_MIN = 102
TICKS_MAX = 512
TICKS_CENTER = 307
DEFAULT_TICKS_PER_DEG = (TICKS_MAX - TICKS_MIN) / 180

SERVOS = {
    "shoulder": {
        "channel": 0,
        "offset": 0.14,
        "ticks_per_deg": 2.7318,
        "min": 0,
        "max": 180,
    },
    "elbow": {
        "channel": 1,
        "offset": 5.22,
        "ticks_per_deg": 2.6842,
        "min": 0,
        "max": 180,
    },
    "z": {
        "channel": 2,
        "offset": 9.31,
        "ticks_per_deg": -2.5407,
        "min": 9.4,
        "max": 145.4,  # carriage top = 76 mm
    },
    "gripper": {
        "channel": 3,
        "offset": 0,
        "ticks_per_deg": DEFAULT_TICKS_PER_DEG,
        "min": 0,
        "max": 180,
    },
}


def angle_to_pulse_us(angle):
    return PULSE_MIN_US + (angle / 180) * (PULSE_MAX_US - PULSE_MIN_US)


def pulse_us_to_ticks(pulse_us):
    return round(pulse_us / TICK_US)


def servo_angle_to_ticks(joint, angle):
    ticks = round(TICKS_CENTER + (angle - 90) * SERVOS[joint]["ticks_per_deg"])
    if not TICKS_MIN <= ticks <= TICKS_MAX:
        raise ValueError(f"{joint}: {ticks} ticks outside {TICKS_MIN}-{TICKS_MAX}")
    return ticks


def ticks_to_servo_angle(joint, ticks):
    return 90 + (ticks - TICKS_CENTER) / SERVOS[joint]["ticks_per_deg"]


def fit_two_points(ideal1, ticks1, ideal2, ticks2):
    ticks_per_deg = (ticks2 - ticks1) / (ideal2 - ideal1)
    offset = (ticks1 - TICKS_CENTER) / ticks_per_deg + 90 - ideal1
    return offset, ticks_per_deg


def fit_points(points):
    n = len(points)
    mean_i = sum(i for i, _ in points) / n
    mean_t = sum(t for _, t in points) / n
    spread = sum((i - mean_i) ** 2 for i, _ in points)
    ticks_per_deg = sum((i - mean_i) * (t - mean_t) for i, t in points) / spread
    offset = (mean_t - TICKS_CENTER) / ticks_per_deg + 90 - mean_i
    return offset, ticks_per_deg


def height_to_angle(height_mm):
    return math.degrees(height_mm / GEAR_RADIUS_MM)


def angle_to_height(angle):
    return math.radians(angle) * GEAR_RADIUS_MM


def check_limits(joint, servo_angle):
    low = SERVOS[joint]["min"]
    high = SERVOS[joint]["max"]
    if not low <= servo_angle <= high:
        raise ValueError(f"{joint}: {servo_angle:.1f} deg outside {low}-{high}")


def joint_to_servo_angle(joint, value):
    if joint == "shoulder":
        servo_angle = value
    elif joint == "elbow":
        servo_angle = value + 180
    elif joint == "z":
        servo_angle = height_to_angle(value)
    elif joint == "gripper":
        servo_angle = value
    else:
        raise ValueError(f"unknown joint: {joint}")

    servo_angle += SERVOS[joint]["offset"]
    check_limits(joint, servo_angle)
    return servo_angle


def servo_to_joint_angle(joint, servo_angle):
    value = servo_angle - SERVOS[joint]["offset"]
    if joint == "elbow":
        return value - 180
    if joint == "z":
        return angle_to_height(value)
    return value


if __name__ == "__main__":
    for angle, expected in ((0, 102), (90, 307), (180, 512)):
        ticks = pulse_us_to_ticks(angle_to_pulse_us(angle))
        status = "ok" if ticks == expected else f"WRONG, expected {expected}"
        print(f"{angle:>3} deg -> {ticks} ticks  {status}")
        SERVOS["test"] = {"offset": 0, "ticks_per_deg": DEFAULT_TICKS_PER_DEG}
        model = servo_angle_to_ticks("test", angle)
        status = "ok" if model == expected else f"WRONG, expected {expected}"
        print(f"{angle:>3} deg -> {model} ticks (model)  {status}")

    offset, tpd = fit_two_points(124.0, 400, 56.0, 250)
    back = TICKS_CENTER + (124.0 + offset - 90) * tpd
    status = "ok" if abs(back - 400) < 1e-9 else "WRONG"
    print(f"fit: offset {offset:.2f}, {tpd:.3f} ticks/deg  {status}")

    offset2, tpd2 = fit_points([(124.0, 400), (56.0, 250)])
    status = (
        "ok" if abs(offset2 - offset) < 1e-9 and abs(tpd2 - tpd) < 1e-9 else "WRONG"
    )
    print(f"fit_points, 2 points = fit_two_points  {status}")
    offset3, tpd3 = fit_points([(124.0, 400), (56.0, 250), (90.0, 327)])
    back = TICKS_CENTER + (90.0 + offset3 - 90) * tpd3
    status = "ok" if abs(back - 977 / 3) < 1e-6 else f"WRONG ({back:.2f})"
    print(f"fit_points, 3 points least squares  {status}")

    for height, expected in ((0, 0.0), (84, 150.4), (100, 179.0)):
        angle = height_to_angle(height)
        status = "ok" if abs(angle - expected) < 0.1 else f"WRONG, expected {expected}"
        print(f"{height:>3} mm  -> {angle:.1f} deg  {status}")

    x, y = square_to_xy(4, 3)
    theta1, theta2 = inverse_kinematics(x, y)
    for joint, value, expected in (("shoulder", theta1, 94.1), ("elbow", theta2, 70.8)):
        angle = joint_to_servo_angle(joint, value) - SERVOS[joint]["offset"]
        status = "ok" if abs(angle - expected) < 0.1 else f"WRONG, expected {expected}"
        print(f"e4 {joint:<8} -> {angle:.1f} deg  {status}")

    for joint, value in (("z", 120), ("wrist", 10)):
        try:
            joint_to_servo_angle(joint, value)
            print(f"{joint} {value}: WRONG, no error")
        except ValueError as error:
            print(f"{joint} {value}: ok ({error})")
