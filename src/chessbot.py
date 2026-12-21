import argparse
import datetime
import time
from pathlib import Path

import chess
import chess.engine
import chess.pgn

import arm
import robot_link as link
from move_planner import move_to_actions

ROOT = Path(__file__).resolve().parent.parent
GAMES_DIR = ROOT / "games"
CALIB_FILE = ROOT / "calib.npy"

HUMAN = chess.BLACK  # the robot plays white: its pieces start on ranks 1-2, next to the arm
ROBOT = not HUMAN
ELO_DEFAULT = 3190  # Stockfish maximum; the robot menu can set 1400-2800
THINK_TIME_S = 1.0
CAMERA_INDEX = None  # None = first USB camera (not the laptop one)
CAMERA_SETTLE_S = 0.5

PROMO_PIECES = {"Q": chess.QUEEN, "R": chess.ROOK, "B": chess.BISHOP, "N": chess.KNIGHT}


class QuitGame(Exception):
    pass


class Bot:
    def __init__(self, args):
        self.dry_run = args.dry_run
        self.keyboard = args.keyboard or args.dry_run
        self.port = args.port
        self.engine = None
        self.elo = ELO_DEFAULT
        self.cap = None
        self.matrix = None

    def show(self, text):
        print(f"[screen] {text}")
        if not self.dry_run:
            link.show(text)

    def start(self):
        link.DRY_RUN = self.dry_run
        link.connect(self.port)
        if not self.dry_run:
            self.show("Arm to park + Enter")
            input("Z at the bottom, arm at the park position by hand, then Enter: ")
        arm.wake()
        arm.park()

        self.engine = chess.engine.SimpleEngine.popen_uci("stockfish")
        self.set_elo(ELO_DEFAULT)

        if not self.keyboard:
            import camera

            self.camera = camera
            self.cap = camera.open_camera(CAMERA_INDEX)
            self.matrix = camera.load_or_calibrate(self.cap, str(CALIB_FILE))

    def set_elo(self, elo):
        option = self.engine.options["UCI_Elo"]
        self.elo = max(option.min, min(option.max, elo))
        self.engine.configure({"UCI_LimitStrength": True, "UCI_Elo": self.elo})
        print(f"engine Elo: {self.elo}")

    def shutdown(self):
        steps = [
            ("park", arm.park),
            ("servos off", arm.relax),
            ("screen", lambda: self.show("Bye")),
            ("serial", link.close),
        ]
        if self.engine is not None:
            steps.append(("engine", self.engine.quit))
        if self.cap is not None:
            steps.append(("camera", self.cap.release))
        for name, step in steps:
            try:
                step()
            except (link.RobotError, OSError, ValueError, RuntimeError) as error:
                print(f"shutdown {name} failed: {error}")

    def wait_menu(self):
        if self.dry_run:
            while True:
                text = input("\nEnter = new game, 'elo 1800' = set Elo, q = quit: ")
                text = text.strip().lower()
                if text == "":
                    return "NEWGAME"
                if text == "q":
                    return "QUIT"
                if text.startswith("elo ") and text[4:].isdigit():
                    self.set_elo(int(text[4:]))

        self.show("MENU")
        print("waiting for the menu on the robot ...")
        while True:
            event = link.wait_event("MENU ")
            parts = event.split()
            if parts[1] == "NEWGAME":
                return "NEWGAME"
            if parts[1] == "QUIT":
                return "QUIT"
            if parts[1] == "ELO" and len(parts) == 3 and parts[2].isdigit():
                self.set_elo(int(parts[2]))

    def ask_promotion(self):
        if self.dry_run:
            while True:
                letter = input("Promote to (q/r/b/n): ").strip().upper()
                if letter in PROMO_PIECES:
                    return PROMO_PIECES[letter]
        link.ask_promo()
        event = link.wait_event("PROMO ")
        return PROMO_PIECES.get(event.split()[1], chess.QUEEN)

    def complete_promotion(self, board, move):
        queen_move = chess.Move(move.from_square, move.to_square, chess.QUEEN)
        if move.promotion is None and queen_move in board.legal_moves:
            move = queen_move
        if move.promotion is not None and move.promotion == chess.QUEEN:
            piece = self.ask_promotion()
            move = chess.Move(move.from_square, move.to_square, piece)
        return move

    def reject(self, text):
        print(text)
        self.show(text)

    def human_move_keyboard(self, board):
        while True:
            text = input("Your move (e.g. e2e4, quit): ").strip()
            if text == "quit":
                raise QuitGame
            move = None
            try:
                move = chess.Move.from_uci(text)
            except ValueError:
                try:
                    move = board.parse_san(text)
                except ValueError:
                    pass
            if move is not None and move.promotion is None:
                move = self.complete_promotion(board, move)
            if move is None or move not in board.legal_moves:
                self.reject("Illegal! Try again")
                continue
            return move

    def human_move_camera(self, board):
        time.sleep(CAMERA_SETTLE_S)
        before = self.camera.grab(self.cap)
        link.clear_events()
        while True:
            link.wait_event("BTN OK")
            after = self.camera.grab(self.cap)
            move = self.camera.detect_live(board, before, after, self.matrix)
            if move is None:
                self.reject("Not seen - fix + press OK")
                continue
            if move.promotion is not None:
                move = self.complete_promotion(board, move)
            print(f"you played {board.san(move)}")
            return move

    def human_turn(self, board):
        if self.keyboard:
            print()
            print(board)
            self.show("Your move")
            move = self.human_move_keyboard(board)
        else:
            self.show("Your move - press OK")
            move = self.human_move_camera(board)
        board.push(move)

    def robot_turn(self, board):
        self.show("Thinking...")
        root_moves = [
            m for m in board.legal_moves if m.promotion in (None, chess.QUEEN)
        ]
        result = self.engine.play(
            board, chess.engine.Limit(time=THINK_TIME_S), root_moves=root_moves
        )
        move = result.move
        san = board.san(move)
        print(f"robot plays {san}")
        actions = move_to_actions(board, move)

        self.show(f"My move: {san}")
        for from_location, to_location in actions:
            arm.pick_and_place(from_location, to_location)
        arm.park()

        board.push(move)

    def finish_game(self, board):
        outcome = board.outcome(claim_draw=True)
        print()
        print(board)
        print(f"Result: {board.result(claim_draw=True)} ({outcome.termination.name})")
        if outcome.winner == HUMAN:
            text = "You win!"
        elif outcome.winner == ROBOT:
            text = "Checkmate - I win"
        else:
            text = "Draw"
        arm.park()
        self.save_pgn(board)
        if self.dry_run:
            self.show(text)
            return
        self.show(f"{text} - OK = menu")
        link.clear_events()
        link.wait_event("BTN OK")

    def save_pgn(self, board):
        if not board.move_stack:
            return
        game = chess.pgn.Game.from_board(board)
        now = datetime.datetime.now()
        game.headers["Event"] = "scara-chess"
        game.headers["Date"] = now.strftime("%Y.%m.%d")
        game.headers["White"] = (
            "Human" if HUMAN == chess.WHITE else f"Robot ({self.elo})"
        )
        game.headers["Black"] = (
            "Human" if HUMAN == chess.BLACK else f"Robot ({self.elo})"
        )
        game.headers["Result"] = board.result(claim_draw=True)
        GAMES_DIR.mkdir(exist_ok=True)
        path = GAMES_DIR / f"{now.strftime('%Y-%m-%d_%H%M%S')}.pgn"
        path.write_text(str(game) + "\n")
        print(f"saved {path}")

    def play_game(self):
        board = chess.Board()
        while not board.is_game_over(claim_draw=True):
            if board.turn == HUMAN:
                self.human_turn(board)
            else:
                self.robot_turn(board)
        self.finish_game(board)

    def run(self):
        try:
            self.start()
            while self.wait_menu() == "NEWGAME":
                self.play_game()
        except (KeyboardInterrupt, QuitGame):
            print("\nstopped")
        finally:
            self.shutdown()


def parse_args():
    parser = argparse.ArgumentParser(description="SCARA chess robot")
    parser.add_argument(
        "--keyboard", action="store_true", help="type your moves instead of the camera"
    )
    parser.add_argument(
        "--dry-run",
        action="store_true",
        help="no robot, no camera (implies --keyboard)",
    )
    parser.add_argument(
        "--port", default=link.SERIAL_PORT, help="serial port of the ESP32"
    )
    return parser.parse_args()


if __name__ == "__main__":
    Bot(parse_args()).run()
