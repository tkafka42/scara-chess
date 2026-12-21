# Chess Robot

[![tests](https://github.com/tkafka42/scara-chess/actions/workflows/tests.yml/badge.svg)](https://github.com/tkafka42/scara-chess/actions/workflows/tests.yml)
![Python](https://img.shields.io/badge/python-3.12+-blue)
![License](https://img.shields.io/badge/license-MIT-green)

<img src="docs/logo.png" align="right" width="280" alt="scara-chess logo">

A chess robot with a 2-link SCARA arm that plays against you on a real wooden board. A camera watches the board, the program decides on a move, and the arm picks up and places the pieces.

> **Status: done.** The robot plays real games: it sees your move with the camera, Stockfish answers and the arm moves the pieces, captures included.

## Demo

Here's a video of it playing against my brother:

<a href="docs/first_game.mp4"><img src="docs/first_game.webp" width="360" alt="The robot playing its first game"></a>

*First game, the game part sped up 40×. Click it for the video.*

## Table of Contents

- [Demo](#demo)
- [How it works](#how-it-works)
- [Design decisions](#design-decisions)
  - [The board](#the-board)
  - [Where the arm stands](#where-the-arm-stands)
  - [Why 26 cm per link](#why-26-cm-per-link)
  - [Why link 2 runs above link 1](#why-link-2-runs-above-link-1)
  - [Which of the two IK solutions](#which-of-the-two-ik-solutions)
  - [The Z axis](#the-z-axis)
  - [Seeing the board](#seeing-the-board)
  - [Parts sourcing](#parts-sourcing)
- [Hardware](#hardware)
  - [Measured MG996R (calipers)](#measured-mg996r-calipers)
- [What went wrong (and how I fixed it)](#what-went-wrong-and-how-i-fixed-it)
- [Project structure](#project-structure)
- [Math](#math)
- [Getting started](#getting-started)
- [Roadmap](#roadmap)
- [CAD files](#cad-files)
- [How I use AI in this project](#how-i-use-ai-in-this-project)
- [License](#license)

## How it works

```
camera ──> move detection ──> chess logic ──> kinematics ──> servos
(OpenCV)   (compare squares)   (python-chess)  (IK, angles)   (ESP32 + PCA9685)
```

1. The camera is calibrated once: click the four corners of the board on the live picture.
2. After every move it checks which squares changed and works out the move.
3. The chess logic validates the move, and Stockfish (up to its maximum, 3190 Elo) picks a reply. The robot plays white.
4. Every square has its own servo positions, measured once with the camera (see [tools/arm_camera_calibration](tools/arm_camera_calibration/)).
5. A Z axis (rack and pinion) lifts the arm, and the 2-finger gripper grabs the piece.

Special moves are broken into simple pick-and-place actions:

- **Capture:** move the captured piece to the box first, then make the move.
- **Castling:** king first, then rook.
- **En passant:** remove the pawn next to the target square.
- **Promotion:** pawn to the box, queen from the reserve.

## Design decisions

### The board

Everything starts from the real board (measured from a CAD drawing, in mm):

| | Value |
|---|---|
| Board outside | 364.3 × 364.3 |
| Border (outer edge → grid) | 19.5 |
| Square | 38.3 |
| Line between squares | 2.1 |
| **Square centre → square centre** | **40.4** |
| Board thickness | 61.3 |
| Tallest piece (king) | 69 |

### Where the arm stands

The shoulder sits **30 mm in front of both board edges, diagonally off the a1 corner**. The centre of a1 is 19.5 + 2.1 + 19.15 = 40.75 mm from the board edge, plus 30 mm gives 70.75 mm. So every square centre is at

```
x = 7.075 + 4.04 · file     y = 7.075 + 4.04 · rank     (cm, file/rank = 0…7)
```

That puts a1 at **10.01 cm** and h8 at **50.0 cm** from the shoulder.

### Why 26 cm per link

- A straight arm reaches `L1 + L2`. The farthest square is h8 at 50 cm, and I added **2 cm reserve** so the arm never has to be fully stretched: `L1 + L2 = 52 cm`.
- I made both links **the same length**, so **L1 = L2 = 26 cm**. That makes the triangle shoulder–elbow–gripper isosceles, which keeps the math simple (see [MATH.md](MATH.md)). It also lets the arm fold up completely, because `|L1 − L2| = 0`.

### Why link 2 runs above link 1

The nearest square is the problem, not the farthest one. With the links side by side, the elbow can only bend to about 150°. That gives a minimum reach of `2 · 26 · sin(15°) ≈ 13.46 cm`, so **a1, a2 and b1 would be unreachable**.

Solving `2 · 26 · sin(x/2) = 10.01` gives an inner angle of 22.2°, so the elbow has to bend to **θ2 ≈ 158°**. That only works if **link 2 runs one level above link 1** and can swing over it, like real SCARA robots do. The elbow servo points up and link 2 sits on its horn, with a 608ZZ bearing to take the load off the servo.

### Which of the two IK solutions

Every point can be reached with the elbow on either side. I use the solution where `θ1 = β + α`. Over all 64 squares it keeps the shoulder between **57.4° and 136.6°**, so it fits a 0–180° servo without any offset. The elbow then needs a range of 126°.

### The Z axis

The whole arm moves up and down on a carriage: two 8 mm rods with LM8UU bearings, and an MG996R with a gear that climbs a fixed rack.

- **How high:** the gripper takes a piece about 1 cm above the board. While carrying it, the bottom of the piece should be 1.5 cm above the king (6.9 cm). So the carriage has to lift **about 8.4 cm**.
- **Gear:** module 1, 64 teeth, pitch radius 32 mm. The height is `Δz = r · Δθ`, so **1° ≈ 0.56 mm** and the 84 mm need **about 150°** of servo travel. A full 180° would give 100 mm.
- **Load:** torque = weight × radius. With a 32 mm radius, the MG996R (about 10 kg·cm) has plenty of reserve for the arm.
- The board is 6.13 cm thick, so the column stands on the table and the gripper starts working above that height.
- **In practice:** the carriage tops out at 76 mm. The arm travels at **72 mm**, 4 mm below the top: a servo that is told to go past a mechanical stop keeps pushing and burns out (that is how I lost one Z servo).

### Seeing the board

Black pieces on dark squares are hard to tell apart, so the camera does not try to recognise every piece. It is calibrated on the empty board and on the starting position, then only checks **which squares changed** after a move. Since the program always knows the current position, this is enough to work out the move. Coloured dots on the pieces are plan B, if this turns out to be unreliable.

### Parts sourcing

Since July 2026 the EU charges an extra import fee on every item in small parcels from China. For a cart full of cheap parts, the fees were higher than the parts themselves, so I bought from EU shops and Amazon.de instead.

## Hardware

| Part | Use |
|---|---|
| ESP32 DevKit | controller |
| PCA9685 | 16-channel servo driver |
| 3× MG996R | shoulder, elbow, Z axis |
| SG90 | gripper |
| Adjustable power supply 3–12 V / 5 A, set to 6.0 V | servo power, wired straight to the PCA9685 |
| 2× 8 mm rods, 4× LM8UU, 4× SK8 | Z axis guide |
| 608ZZ bearings | shoulder and elbow |
| OLED 0.96" + buttons | menu |
| USB webcam | board recognition |
| 3D-printed parts (PETG / PLA) | column, carriage, arm, gripper, electronics box |

### Measured MG996R (calipers)

| | mm |
|---|---|
| Body | 40.35 × 19.75 × 39.3 |
| Mounting flange | 54.35 long, 2.85 thick, underside 28.6 above the bottom |
| Flange holes | Ø4.2, spaced 49.5 × 9.7 |
| Shaft | Ø5.75 × 5.8, 8.6 from the body edge |
| Round horn | Ø20.9, 2.3 thick, hub Ø8.7 × 3.2, 4 holes Ø1.5 on Ø14.3 |

## What went wrong (and how I fixed it)

For about two months the arm "never went exactly to a1": it shook, landed somewhere different every time and sometimes did not move at all. The code and the design were fine. The real causes:

- **Weak power.** The servos ran from an LM2596 step-down module, which can give about 2 A. Shoulder and elbow starting together need 3–5 A for a moment, so the voltage dropped, the servos went weak and the ESP32 sometimes restarted mid-move. **Fix:** a 5 A power supply at 6.0 V straight to the PCA9685, the ESP32 on USB only, servo power not through the breadboard.
- **Loose breadboard wires.** Some ground and signal wires had come out of the breadboard.
- **Calibration by eye.** My hand-made marks were taken while the power was unstable and were 2–4 cm off. **Fix:** an ArUco marker on the arm and the camera measured all 64 squares; two squares nudged dead centre by eye gave the offset between marker and gripper.
- **Speed.** The arm was fast enough to fling pieces off. It now moves at a third of the old speed and waits for the swing to settle before going down.

`src/repeat_test.py` checks with the camera whether the arm lands on the same spot every time. After the power fix: within about ±3 mm.

## Project structure

| File | What it does |
|---|---|
| `src/chessbot.py` | main program: menu, game loop, Stockfish, end of game, safe shutdown |
| `src/beta_chessbot.py` | same game, but every move is confirmed with Enter on the laptop; saves the game, `--resume` |
| `src/fine_tune.py` | nudge single squares, the box or the reserve dead centre by eye |
| `src/repeat_test.py` | camera test: does the arm land on the same spot every time, does it shake? |
| `tools/arm_camera_calibration/` | how all 64 squares were measured with the camera |
| `src/camera.py` | camera calibration and move detection |
| `src/move_planner.py` | chess move → pick-and-place actions (capture, castling, en passant, promotion) |
| `src/arm.py` | pick and place, park position, smooth motion |
| `src/robot_link.py` | serial link to the ESP32: commands, answers and button events |
| `src/calibrate.py` | interactive tool to find offsets, limits, heights and positions |
| `src/kinematics.py` | square → coordinates, inverse and forward kinematics, self test |
| `src/play_in_terminal.py` | play against the bot in the terminal, without hardware |
| `src/servo_settings.py` | joint angles → servo angles → PCA9685 ticks, limit checks |
| `firmware/chessbot/` | ESP32 firmware: servos, OLED menu, buttons, serial protocol |
| `docs/` | notes, sketches, photos |

## Math

The full derivation (square coordinates, distance formula, inverse and forward kinematics, worked examples) is in **[MATH.md](MATH.md)**, together with photos of my hand-written notes. `kinematics.py` checks IK → FK on all 64 squares: **64/64 ok**.

## Getting started

```bash
git clone https://github.com/tkafka42/scara-chess.git
cd scara-chess
sudo pacman -S stockfish   # or the stockfish package of your distro
python -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt

python src/kinematics.py        # self test, should print 64/64 ok
python src/play_in_terminal.py  # play without the robot

python src/chessbot.py --dry-run   # whole program without robot and camera
python src/camera.py --calibrate    # calibrate the camera: click a1, h1, h8, a8 on the live picture
python src/calibrate.py            # calibrate the arm, copy the printed values into the code
python src/repeat_test.py          # camera check: does the arm land on the same spot every time?
python src/fine_tune.py c3 f6      # nudge single squares dead centre by eye (a/d shoulder, w/s elbow, ok)
python src/arm.py --robot          # test: e2 -> e4, d5 -> box, reserve -> a8
python src/chessbot.py --keyboard  # play with the robot, type your moves
python src/chessbot.py             # play with the robot and the camera
python src/beta_chessbot.py        # same, but confirm every move with Enter on the laptop
python src/beta_chessbot.py --resume   # continue a stopped game
```

The firmware needs the libraries **Adafruit PWM Servo Driver**, **Adafruit SSD1306** and **Adafruit GFX**:

```bash
arduino-cli compile -b esp32:esp32:esp32 firmware/chessbot
arduino-cli upload -b esp32:esp32:esp32 -p /dev/ttyUSB0 firmware/chessbot
```

## Roadmap

- [x] Chess logic with python-chess
- [x] Camera calibration
- [x] Inverse and forward kinematics, tested on all 64 squares
- [x] Z axis designed (column, carriage, rack, gear)
- [x] Servo control: angle → PWM, calibration per servo
- [x] Shoulder boom, arm links and 2-finger gripper
- [x] ESP32 firmware: menu, servo commands
- [x] Smooth motion (interpolation between start and target)
- [x] Stable servo power
- [x] All 64 squares calibrated with the camera
- [x] Capture box position
- [x] First real game against the robot
- [ ] Reserve position for promotions (set it with `python src/fine_tune.py reserve`)

## CAD files

The OpenSCAD files and STLs for the robot (column, carriage, arm, gripper, camera holder, LED ring) are in [cad/](cad/).

## How I use AI in this project

I write the code for this project myself. I use AI (Claude) as a tutor and reviewer:

- **Review and debugging:** checking my code and math, explaining error messages
- **Optimization:** suggestions for cleaner structure and naming
- **Research:** datasheets, wiring, libraries, concepts

I did the calculations in `MATH.md` myself (see the photos of my notes); AI checked them and pointed out mistakes. Some design ideas came out of those discussions, for example stacking the links and the gear/rack geometry for the Z axis.

Exceptions, so this stays honest:
- The self-test loop at the bottom of `kinematics.py` was written with AI help.
- `servo_settings.py`s self-test written with AI help.
- For the last part (calibration and getting the robot to play), Claude Code wrote code directly: `beta_chessbot.py`, `fine_tune.py`, `repeat_test.py`, everything in `tools/arm_camera_calibration/`, the backlash and mark correction in `arm.py`, the live calibration in `camera.py`, and removing the sound module. It also designed the 2-finger gripper and the LED ring in `cad/`.

## License

MIT, see [LICENSE](LICENSE).
