"""Fine-tune single squares by eye: the arm goes to the square, you nudge it dead centre.

  python src/fine_tune.py c3 f6
  python src/fine_tune.py box reserve     drop spot for captured pieces / spare queen

Put a piece on the square (centred) so you can see whether the open gripper sits around it.
Keys (then Enter):
  a / d     shoulder - / +  (1 tick, 'a3' = 3 ticks)
  w / s     elbow    + / -
  ok        save this square and go to the next one
  skip      keep the old value, next square
  q         stop
Saved to square_ticks.json, the old value is printed so the change is visible.
"""

import argparse

import chess

import arm
import robot_link as link

KEYS = {
    "a": ("shoulder", -1),
    "d": ("shoulder", 1),
    "w": ("elbow", 1),
    "s": ("elbow", -1),
}


def count(word):
    rest = word[1:]
    return int(rest) if rest.isdigit() else 1


def tune(name):
    spot = name in (arm.BOX, arm.RESERVE)
    square = name if spot else chess.parse_square(name)
    table = arm.spot_ticks if spot else arm.square_ticks
    old = table.get(name)
    arm.set_z(arm.Z_TRAVEL_MM)
    arm.go_to(square)
    if name != arm.BOX:  # the box is only dropped into from above
        arm.set_z(arm.Z_PICK_MM)
    print(
        f"\n{name}: shoulder {arm.current_ticks('shoulder')}, elbow {arm.current_ticks('elbow')}"
    )
    while True:
        word = input(f"{name}> ").strip().lower()
        if word in ("ok", "skip", "q"):
            break
        if word[:1] in KEYS and (len(word) == 1 or word[1:].isdigit()):
            joint, sign = KEYS[word[0]]
            arm.nudge_ticks(joint, sign * count(word))
            print(
                f"  shoulder {arm.current_ticks('shoulder')}, elbow {arm.current_ticks('elbow')}"
            )
        else:
            print("  a/d shoulder, w/s elbow, ok, skip, q")
    if word == "ok":
        table[name] = {
            "shoulder": arm.current_ticks("shoulder"),
            "elbow": arm.current_ticks("elbow"),
        }
        arm.save_spot_ticks() if spot else arm.save_square_ticks()
        print(f"  saved {name}: {table[name]}  (was {old})")
    arm.set_z(arm.Z_TRAVEL_MM)
    return word != "q"


def main():
    parser = argparse.ArgumentParser(description="nudge squares dead centre by eye")
    parser.add_argument("squares", nargs="+")
    parser.add_argument("--port", default=link.SERIAL_PORT)
    args = parser.parse_args()
    link.DRY_RUN = False
    link.connect(args.port)
    try:
        arm.wake()
        for name in args.squares:
            if not tune(name):
                break
    finally:
        try:
            arm.park()
        finally:
            arm.relax()


if __name__ == "__main__":
    main()
