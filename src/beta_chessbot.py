"""Beta: play with the camera, but confirm everything on the laptop instead of the robot buttons.

  python src/beta_chessbot.py

- Menu on the laptop: Enter = new game, 'elo 2000', q = quit.
- Your move: move the piece on the board, then press Enter on the laptop.
  The camera says which move it saw; Enter confirms it, or type the right move (e2e4 / Nf3),
  'r' looks again.  Nothing is played before you confirm.
- After the robot's move: check that its piece really stands where it should, then Enter.
- Every move is saved to games/current_moves.txt.  If the game had to be stopped:
    python src/beta_chessbot.py --resume                  continue the saved game
    python src/beta_chessbot.py --moves "e2e4 e7e5 ..."   continue from these moves
  Set the pieces on the board to that position first (it is printed at the start).
"""

import argparse

import chess

import chessbot
from chessbot import PROMO_PIECES, Bot, QuitGame


def typed_move(board, text):
    """A move typed as e2e4 or Nf3, or None if it is not a legal move."""
    for parse in (chess.Move.from_uci, board.parse_san):
        try:
            move = parse(text)
        except ValueError:
            continue
        if move in board.legal_moves:
            return move
        queen = chess.Move(move.from_square, move.to_square, chess.QUEEN)
        if move.promotion is None and queen in board.legal_moves:
            return queen
    return None


MOVES_FILE = chessbot.ROOT / "games" / "current_moves.txt"


def save_moves(board):
    MOVES_FILE.parent.mkdir(exist_ok=True)
    MOVES_FILE.write_text(" ".join(m.uci() for m in board.move_stack) + "\n")


class BetaBot(Bot):
    def __init__(self, args, start_moves=()):
        super().__init__(args)
        self.start_moves = list(start_moves)

    def play_game(self):
        board = chess.Board()
        for text in self.start_moves:
            move = typed_move(board, text)
            if move is None:
                raise SystemExit(f"saved move {text!r} is not legal here")
            board.push(move)
        if self.start_moves:
            print(f"continuing after {len(self.start_moves)} moves:")
            print(board)
            input("Set the pieces exactly like this, then Enter: ")
        self.start_moves = []  # the next game starts fresh
        while not board.is_game_over(claim_draw=True):
            if board.turn == chessbot.HUMAN:
                self.human_turn(board)
            else:
                self.robot_turn(board)
            save_moves(board)
        self.finish_game(board)

    def wait_menu(self):
        self.show("Menu on the laptop")
        while True:
            text = input("\nEnter = new game, 'elo 2000' = set Elo, q = quit: ")
            text = text.strip().lower()
            if text == "":
                return "NEWGAME"
            if text == "q":
                return "QUIT"
            if text.startswith("elo ") and text[4:].isdigit():
                self.set_elo(int(text[4:]))

    def ask_promotion(self):
        while True:
            letter = input("Promote to (q/r/b/n): ").strip().upper()
            if letter in PROMO_PIECES:
                return PROMO_PIECES[letter]

    def human_turn(self, board):
        print()
        print(board)
        self.show("Your move - Enter on PC")
        board.push(self.human_move_camera(board))

    def human_move_camera(self, board):
        chessbot.time.sleep(chessbot.CAMERA_SETTLE_S)
        before = self.camera.grab(self.cap)
        while True:
            text = input("Make your move, then Enter (or type it, 'quit'): ").strip()
            if text == "quit":
                raise QuitGame
            if text:
                move = typed_move(board, text)
                if move is None:
                    print("  not a legal move")
                    continue
                return self.complete_promotion(board, move)

            after = self.camera.grab(self.cap)
            move = self.camera.detect_live(board, before, after, self.matrix)
            if move is None:
                self.reject("Not seen")
                print(
                    "  camera did not see a legal move: fix the pieces + Enter, or type it"
                )
                continue

            print(f"  camera thinks you played: {board.san(move)}  ({move.uci()})")
            self.show(f"You: {board.san(move)}? Enter")
            answer = input(
                "  Enter = correct, r = look again, or type the right move: "
            )
            answer = answer.strip()
            if answer == "":
                return self.complete_promotion(board, move)
            if answer.lower() == "r":
                continue
            corrected = typed_move(board, answer)
            if corrected is None:
                print("  not a legal move, try again")
                continue
            return self.complete_promotion(board, corrected)

    def robot_turn(self, board):
        super().robot_turn(board)
        print()
        print(board)
        input(
            f"Robot played {board.peek().uci()}: check its piece stands right, then Enter: "
        )


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description="SCARA chess robot, beta")
    parser.add_argument("--resume", action="store_true", help="continue the saved game")
    parser.add_argument("--moves", default="", help='continue from "e2e4 e7e5 ..."')
    parser.add_argument("--port", default=chessbot.link.SERIAL_PORT)
    args = parser.parse_args()
    args.keyboard = False
    args.dry_run = False
    moves = args.moves.split()
    if args.resume:
        moves = MOVES_FILE.read_text().split() if MOVES_FILE.exists() else []
    BetaBot(args, moves).run()
