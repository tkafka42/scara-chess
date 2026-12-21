import os
import sys

import chess
import cv2
import numpy as np

CORNER_NAMES = ["a1", "h1", "h8", "a8"]
SIZE = 800
SQ = SIZE // 8
points = []
# click the OUTER CORNERS of the playing area at a1, h1, h8, a8 (where the outer squares meet the frame);
# they land on the corners of the warped image
CORNERS_DST = np.float32([[0, SIZE], [SIZE, SIZE], [SIZE, 0], [0, 0]])
WIDTH, HEIGHT = 1280, 720  # calibration is only valid for this resolution
MIN_MOVE_SCORE = 8.0
FLUSH_FRAMES = 5


def on_click(event, x, y, flags, param):
    if event == cv2.EVENT_LBUTTONDOWN and len(points) < 4:
        points.append((x, y))


def calibrate(img):
    points.clear()
    cv2.namedWindow("Board")
    cv2.setMouseCallback("Board", on_click)

    while len(points) < 4:
        view = img.copy()
        for x, y in points:
            cv2.circle(view, (x, y), 8, (0, 0, 255), -1)
        name = CORNER_NAMES[len(points)]
        cv2.putText(
            view,
            f"Click the {name} CORNER",
            (20, 40),
            cv2.FONT_HERSHEY_SIMPLEX,
            1.0,
            (0, 255, 0),
            2,
        )
        cv2.imshow("Board", view)
        cv2.waitKey(30)

    src = np.float32(points)
    return cv2.getPerspectiveTransform(src, CORNERS_DST)


def warp(img, matrix):
    return cv2.warpPerspective(img, matrix, (SIZE, SIZE))


def square_box(square, margin=0.0):
    file = chess.square_file(square)
    rank = chess.square_rank(square)
    x0 = file * SQ
    y0 = (7 - rank) * SQ
    m = int(SQ * margin)
    return x0 + m, y0 + m, x0 + SQ - m, y0 + SQ - m


def draw_grid(warped):
    view = warped.copy()
    for field in chess.SQUARES:
        x0, y0, x1, y1 = square_box(field)
        cv2.rectangle(view, (x0, y0), (x1, y1), (0, 255, 0), 1)
        name = chess.square_name(field)
        cv2.putText(
            view, name, (x0 + 5, y0 + 20), cv2.FONT_HERSHEY_SIMPLEX, 0.5, (0, 255, 0), 1
        )
    return view


def prep(img):
    gray = cv2.cvtColor(img, cv2.COLOR_BGR2GRAY)
    return cv2.GaussianBlur(gray, (21, 21), 0)


def print_top(scores, n=6):
    top = sorted(scores.items(), key=lambda kv: kv[1], reverse=True)[:n]
    for sq, value in top:
        print(f"{chess.square_name(sq)}: {value:.1f}")


def compare_images(before, after):
    a = prep(before)
    b = prep(after)
    diff = cv2.absdiff(a, b)

    raw = {}
    for sq in chess.SQUARES:
        x0, y0, x1, y1 = square_box(sq, 0.15)
        part = diff[y0:y1, x0:x1]
        raw[sq] = float(part.mean())

    noise = float(np.median(list(raw.values())))
    scores = {}
    for sq, value in raw.items():
        scores[sq] = value - noise
    return scores


def wait_for_q():
    while True:
        key = cv2.waitKey(0) & 0xFF
        if key == ord("q"):
            break


def touched_squares(board, move):
    squares = {move.from_square, move.to_square}
    rank = chess.square_rank(move.from_square)

    if board.is_kingside_castling(move):
        squares |= {chess.square(7, rank), chess.square(5, rank)}

    elif board.is_queenside_castling(move):
        squares |= {chess.square(0, rank), chess.square(3, rank)}

    if board.is_en_passant(move):
        file = chess.square_file(move.to_square)
        squares.add(chess.square(file, rank))

    return squares


def detect_move(board, scores):
    best_move = None
    best_score = -1.0

    for move in board.legal_moves:
        if move.promotion and move.promotion != chess.QUEEN:
            continue

        squares = touched_squares(board, move)
        weakest = min(scores[sq] for sq in squares)

        if weakest > best_score:
            best_score = weakest
            best_move = move

    if best_score < MIN_MOVE_SCORE:
        return None, best_score

    return best_move, best_score


def find_camera():
    """First capture device that is not the laptop's built-in camera (Linux), else 0."""
    base = "/sys/class/video4linux"
    if not os.path.isdir(base):
        return 0
    for dev in sorted(os.listdir(base), key=lambda d: int(d[5:])):
        with open(os.path.join(base, dev, "name")) as f:
            name = f.read().strip()
        index_file = os.path.join(base, dev, "index")
        if os.path.exists(index_file):
            with open(index_file) as f:
                if f.read().strip() != "0":
                    continue  # metadata node, not a picture
        if "integrated" not in name.lower():
            print(f"camera: using {name} (/dev/{dev})")
            return int(dev[5:])
    return 0


def open_camera(index=None):
    if index is None:
        index = find_camera()
    cap = cv2.VideoCapture(index)
    cap.set(cv2.CAP_PROP_FOURCC, cv2.VideoWriter_fourcc(*"MJPG"))
    cap.set(cv2.CAP_PROP_FRAME_WIDTH, WIDTH)
    cap.set(cv2.CAP_PROP_FRAME_HEIGHT, HEIGHT)
    if not cap.isOpened():
        raise RuntimeError(f"camera {index} not found")
    return cap


def grab(cap):
    for _ in range(FLUSH_FRAMES):
        cap.grab()
    ok, frame = cap.read()
    if not ok:
        raise RuntimeError("camera gave no picture")
    return frame


def save_calib_size(path, frame):
    with open(path + ".size", "w") as f:
        f.write(f"{frame.shape[1]} {frame.shape[0]}\n")


def calib_size_ok(path, frame):
    """The calibration only fits pictures of the size it was made with."""
    try:
        with open(str(path) + ".size") as f:
            w, h = map(int, f.read().split())
    except (OSError, ValueError):
        return False
    return (w, h) == (frame.shape[1], frame.shape[0])


def board_mm(matrix, image_point, square_mm):
    """Camera pixel -> board millimetres (x along the files, y along the ranks, 0/0 = outer corner of a1),
    for a point lying ON the board surface."""
    p = cv2.perspectiveTransform(np.float32([[image_point]]), matrix)[0][0]
    return p[0] / SQ * square_mm, (SIZE - p[1]) / SQ * square_mm


def load_or_calibrate(cap, path):
    if os.path.exists(path) and calib_size_ok(path, grab(cap)):
        return np.load(path)
    print("Camera calibration: click the outer corners of the board at a1, h1, h8, a8")
    frame = grab(cap)
    matrix = calibrate(frame)
    cv2.destroyAllWindows()
    cv2.waitKey(1)
    np.save(path, matrix)
    save_calib_size(path, frame)
    return matrix


def detect_live(board, before, after, matrix):
    scores = compare_images(warp(before, matrix), warp(after, matrix))
    move, score = detect_move(board, scores)
    print(f"camera: best score {score:.1f}")
    return move


def calibrate_live(index, path):
    cap = open_camera(index)
    print(
        "Live view: put the camera where it stays, then press SPACE to freeze the picture (q quits)."
    )
    while True:
        frame = grab(cap)
        cv2.imshow("Camera", frame)
        key = cv2.waitKey(30) & 0xFF
        if key == ord("q"):
            cap.release()
            cv2.destroyAllWindows()
            return
        if key == ord(" "):
            break
    cv2.destroyWindow("Camera")
    print(
        "Click the outer CORNERS of the playing area at a1, h1, h8, a8 (in that order)."
    )
    matrix = calibrate(frame)
    cv2.destroyWindow("Board")
    if os.path.exists(path):
        os.replace(path, path + ".old")
        print(f"old calibration kept as {path}.old")
    np.save(path, matrix)
    save_calib_size(path, frame)
    print(f"saved {path}")
    print("Check: the grid must sit on the squares. q = done, r = redo.")
    while True:
        cv2.imshow("Grid", draw_grid(warp(grab(cap), matrix)))
        key = cv2.waitKey(30) & 0xFF
        if key == ord("q"):
            break
        if key == ord("r"):
            cap.release()
            cv2.destroyAllWindows()
            return calibrate_live(index, path)
    cap.release()
    cv2.destroyAllWindows()


if __name__ == "__main__" and "--calibrate" in sys.argv:
    import argparse

    parser = argparse.ArgumentParser(
        description="calibrate the camera on the real board"
    )
    parser.add_argument("--calibrate", action="store_true")
    parser.add_argument(
        "--index",
        type=int,
        default=None,
        help="camera number (default: first USB camera)",
    )
    args = parser.parse_args()
    root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    calibrate_live(args.index, os.path.join(root, "calib.npy"))
    sys.exit()

if __name__ == "__main__":
    before = cv2.imread("imgs/before.png")
    after = cv2.imread("imgs/after.png")
    if before is None or after is None:
        sys.exit("Images not found, check imgs/before.png and imgs/after.png")

    if os.path.exists("calib.npy"):
        matrix = np.load("calib.npy")
    else:
        matrix = calibrate(before)
        np.save("calib.npy", matrix)

    warped_before = warp(before, matrix)
    warped_after = warp(after, matrix)

    scores = compare_images(warped_before, warped_after)
    print_top(scores)

    board = chess.Board()
    move, conf = detect_move(board, scores)
    if move is None:
        print(f"No move detected (best score {conf:.1f})")
    else:
        print("Detected:", board.san(move), f"{conf:.1f}")

    cv2.imshow("Grid", draw_grid(warped_after))
    wait_for_q()
    cv2.destroyAllWindows()
