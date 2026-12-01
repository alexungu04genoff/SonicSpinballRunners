"""Pair each selected albedo with repeats of the same exported tile."""
import json
from functools import lru_cache
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont, ImageOps


ROOT = Path(__file__).resolve().parent
WIDTH, MARGIN, GAP = 1240, 38, 40
LEFT = 365
RIGHT_X = MARGIN + LEFT + GAP
RIGHT = WIDTH - RIGHT_X - MARGIN
PAPER, INK, RUST, MUTED = "#f4ead8", "#362e2c", "#8a4228", "#645950"
BOARDS = (
    ("Quarry floor and cliff", "01-quarry-floor-and-cliff.png", range(1, 5)),
    ("Terraces and ramps", "02-terraces-and-ramps.png", range(5, 9)),
    ("Archive and specimens", "03-archive-and-specimens.png", range(9, 13)),
    ("Banners, scrub and sapphire", "04-banners-scrub-and-sapphire.png", range(13, 16)),
)
REPEATS = {"xy": (3, 2), "x": (3, 1), "y": (1, 2), "module": (2, 1)}


@lru_cache(maxsize=None)
def font(name, size):
    return ImageFont.truetype(name, size)


def draw_tiles(sheet, tile, x, y, width, height, across=1, down=1):
    period = ImageOps.contain(tile, (width // across, height // down), Image.Resampling.LANCZOS)
    left = x + (width - across * period.width) // 2
    top = y + (height - down * period.height) // 2
    for row in range(down):
        for column in range(across):
            sheet.paste(period, (left + column * period.width, top + row * period.height))
    ImageDraw.Draw(sheet).rectangle(
        (left - 1, top - 1, left + across * period.width, top + down * period.height), outline="#bead96"
    )


def compose(title, filename, group):
    heights = [max(78, min(201, round(LEFT * m["height"] / m["width"]))) for m in group]
    sheet = Image.new("RGB", (WIDTH, 156 + sum(79 + h for h in heights)), PAPER)
    d = ImageDraw.Draw(sheet)
    d.rectangle((0, 0, WIDTH, 102), fill="#392f32")
    d.rectangle((0, 100, WIDTH, 103), fill="#bf8750")
    d.text((MARGIN, 8), "Amber Archive", font=font("georgia.ttf", 46), fill="#fff1d2")
    d.text((MARGIN, 72), "ORIGINAL ZONE   /   REFINED ALBEDO", font=font("segoeuib.ttf", 15), fill="#efc283")
    d.text((WIDTH - MARGIN, 76), title, font=font("georgia.ttf", 24), fill="#f3e5d3", anchor="rs")
    d.text((MARGIN, 116), "SINGLE TILE", font=font("segoeuib.ttf", 15), fill=MUTED)
    d.text((RIGHT_X, 116), "REPEAT PREVIEW", font=font("segoeuib.ttf", 15), fill=MUTED)
    y = 154
    for m, height in zip(group, heights):
        across, down = REPEATS[m["repeat"]]
        d.text((MARGIN, y), m["id"], font=font("segoeuib.ttf", 23), fill=RUST)
        d.text((MARGIN + 62, y), m["name"], font=font("segoeuib.ttf", 23), fill=INK)
        with Image.open(ROOT / "swatches" / (m["id"] + ".png")) as src:
            tile = src.convert("RGB")
        draw_tiles(sheet, tile, MARGIN, y + 36, LEFT, height)
        draw_tiles(sheet, tile, RIGHT_X, y + 36, RIGHT, height, across, down)
        label = "modules" if m["repeat"] == "module" else "repeats"
        d.text((MARGIN, y + 42 + height), f"{tile.width} × {tile.height} px", font=font("segoeui.ttf", 15), fill=MUTED)
        d.text((RIGHT_X, y + 42 + height), f"{across} × {down} {label}", font=font("segoeui.ttf", 15), fill=MUTED)
        y += height + 79
        if m is not group[-1]:
            d.line((MARGIN, y - 10, WIDTH - MARGIN, y - 10), fill="#c8baa5")
    sheet.save(ROOT / filename, optimize=True)


if __name__ == "__main__":
    materials = json.loads((ROOT / "materials.json").read_text(encoding="utf-8"))
    for title, filename, roles in BOARDS:
        compose(title, filename, [m for m in materials if int(m["id"][:-1]) in roles])
