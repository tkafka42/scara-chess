import time

import serial

SERIAL_PORT = "/dev/ttyUSB0"
BAUD_RATE = 115200
DRY_RUN = True
STARTUP_WAIT_S = 2
READY_TIMEOUT_S = 8
REPLY_TIMEOUT_S = 2
SHOW_MAX = 58
EVENT_PREFIXES = ("BTN ", "MENU ", "PROMO ")
RESET_SIGNS = ("Brownout", "rst:", "ets ")

connection = None
buffer = b""
events = []


class RobotError(Exception):
    pass


def connect(port=None):
    global connection, buffer
    if DRY_RUN:
        print("[dry run] no robot connected")
        return

    connection = serial.Serial(port or SERIAL_PORT, BAUD_RATE, timeout=0)
    buffer = b""
    events.clear()
    time.sleep(STARTUP_WAIT_S)

    deadline = time.monotonic() + READY_TIMEOUT_S
    next_ping = 0
    while True:
        now = time.monotonic()
        if now >= deadline:
            raise RobotError("the ESP32 does not answer")
        if now >= next_ping:
            connection.write(b"PING\n")
            next_ping = now + 1
        line = read_line(0.1)
        if line in ("READY", "OK"):
            break

    time.sleep(0.3)
    connection.reset_input_buffer()
    buffer = b""
    send("PING")


def close():
    global connection
    if connection is not None:
        connection.close()
        connection = None


def pop_line():
    global buffer
    if b"\n" not in buffer:
        return None
    line, buffer = buffer.split(b"\n", 1)
    return line.decode("utf-8", errors="replace").strip()


def read_line(timeout):
    global buffer
    deadline = time.monotonic() + timeout
    while True:
        waiting = connection.in_waiting
        if waiting:
            buffer += connection.read(waiting)
        line = pop_line()
        if line:
            return line
        if line is None and time.monotonic() >= deadline:
            return None
        if line is None:
            time.sleep(0.002)


def store_event(line):
    if line == "READY" or any(sign in line for sign in RESET_SIGNS):
        if "Brownout" in line:
            raise RobotError("ESP32 brownout: the servos pull its voltage down")
        raise RobotError("the ESP32 restarted (power problem?)")
    if line.startswith(EVENT_PREFIXES):
        events.append(line)
    else:
        print(f"ESP32 says: {line}")


def send(command):
    if DRY_RUN:
        if not command.startswith("SERVO"):
            print(f"[dry run] {command}")
        return "OK"

    if connection is None:
        raise RobotError("not connected")

    connection.write((command + "\n").encode())
    deadline = time.monotonic() + REPLY_TIMEOUT_S
    while True:
        line = read_line(deadline - time.monotonic())
        if line is None:
            raise RobotError(f"no answer to {command!r}")
        if line == "OK":
            return line
        if line.startswith("ERR"):
            raise RobotError(f"{command!r} -> {line}")
        store_event(line)


def poll():
    if DRY_RUN or connection is None:
        return
    while True:
        line = read_line(0)
        if line is None:
            return
        store_event(line)


def get_event():
    poll()
    if events:
        return events.pop(0)
    return None


def wait_event(prefix=""):
    while True:
        event = get_event()
        if event is not None and event.startswith(prefix):
            return event
        if event is None:
            time.sleep(0.02)


def clear_events():
    poll()
    events.clear()


def send_servo(channel, ticks):
    send(f"SERVO {channel} {ticks}")


def off():
    send("OFF")


def show(text):
    text = " ".join(text.split())[:SHOW_MAX]
    send(f"SHOW {text}")


def ask_promo():
    send("ASK PROMO")


if __name__ == "__main__":
    DRY_RUN = False
    connect()
    print("connected, PING ok")
    show("Hello")
    print("press OK on the robot (Ctrl+C to stop)")
    try:
        print(wait_event())
    finally:
        close()
