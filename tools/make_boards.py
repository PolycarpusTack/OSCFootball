"""Draws our own advertising boards into game/brand: the game's name, and one per club of the league
with its name in its colours (data/league.json). No crests or logos: only words.

    python3 tools/make_boards.py          (needs Pillow)
"""
import json
import os

from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "game")
FONT = os.path.join(ROOT, "fonts", "Exo2-Italic.ttf")
SIZE = (512, 64)  # 8 to 1, as Stadium.BOARD
UP = 4  # drawn this much bigger, then shrunk


def rgb(h: str) -> tuple:
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def light(c: tuple) -> float:
    return (0.3 * c[0] + 0.59 * c[1] + 0.11 * c[2]) / 255


def board(text: str, back: tuple, ink: tuple, trim: tuple, path: str) -> None:
    w, h = SIZE[0] * UP, SIZE[1] * UP
    img = Image.new("RGB", (w, h), back)
    d = ImageDraw.Draw(img)
    d.rectangle([0, 0, w, 5 * UP], fill=trim)
    d.rectangle([0, h - 5 * UP, w, h], fill=trim)
    size = 50 * UP
    while True:  # as big as fits
        font = ImageFont.truetype(FONT, size)
        font.set_variation_by_axes([900])
        box = d.textbbox((0, 0), text, font=font)
        if box[2] - box[0] <= w - 28 * UP:
            break
        size -= UP
    d.text(((w - box[0] - box[2]) / 2, (h - box[1] - box[3]) / 2), text, font=font, fill=ink)
    img.resize(SIZE, Image.LANCZOS).save(path, optimize=True)


def main() -> None:
    blue, yellow = (8, 84, 214), (255, 222, 0)
    board("OLD SKOOL CRAZY FOOTBALL", blue, yellow, yellow, os.path.join(ROOT, "brand", "board_name.png"))
    out = os.path.join(ROOT, "brand", "boards")
    os.makedirs(out, exist_ok=True)
    with open(os.path.join(ROOT, "data", "league.json"), encoding="utf-8") as f:
        teams = json.load(f)["teams"]
    for t in teams:
        back, second = rgb(t["kit"]["shirt"]), rgb(t["kit"]["shirt2"])
        ink = (20, 20, 24) if light(back) > 0.5 else (255, 255, 255)
        trim = second if second != back else ink
        board(t["name"].upper(), back, ink, trim, os.path.join(out, t["short"] + ".png"))


if __name__ == "__main__":
    main()
