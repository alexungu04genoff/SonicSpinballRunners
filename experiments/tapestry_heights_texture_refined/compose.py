"""Pair each refined albedo with a repeated preview made from its exported pixels."""
import json
from functools import lru_cache
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont, ImageOps

ROOT = Path(__file__).resolve().parent
BOARDS = (
    ("Courts and supports", "01-courts-and-supports.png", [1, 2, 3, 4]),
    ("Terraces and runners", "02-terraces-and-runners.png", [5, 6, 7, 8]),
    ("The weaving workshop", "03-weaving-workshop.png", [9, 10, 11, 12]),
    ("Mountain ledges", "04-mountain-ledges.png", [13, 14]),
)
REPEATS = {"floor": (6, 2), "xy": (3, 2), "x": (3, 1), "y": (3, 1), "module": (3, 1)}
WIDTH, MARGIN, RIGHT_X = 1280, 40, 448
LEFT_WIDTH, RIGHT_WIDTH = 346, WIDTH - MARGIN - RIGHT_X
PAPER, INK, HEADER, ACCENT = "#f6f0e2", "#342f3b", "#332c43", "#9d3e51"
MUTED, RULE = "#655e59", "#cfc3af"


@lru_cache(maxsize=None)
def font(name, size):
    return ImageFont.truetype(name, size)


def load_tile(stem):
    with Image.open(ROOT / "swatches" / f"{stem}.png") as file:
        return file.convert("RGB")


def place_samples(sheet, tile, cols, rows, x, y, width, height, accent=None):
    period = ImageOps.contain(tile, (width // cols, height // rows), Image.Resampling.LANCZOS)
    span, rise = cols * period.width, rows * period.height
    left, top = x + (width-span)//2, y + (height-rise)//2
    for row in range(rows):
        for col in range(cols):
            use_accent = accent is not None and col % 2 == 1 and row == (col // 2) % 2
            sample = accent.resize(period.size, Image.Resampling.LANCZOS) if use_accent else period
            sheet.paste(sample, (left + col * period.width, top + row * period.height))
    ImageDraw.Draw(sheet).rectangle((left-1, top-1, left+span, top+rise), outline=RULE)


def compose(title, file, materials):
    heights = []
    for row in materials:
        width, height = row["size"]
        if row["repeat"] == "y":
            width, height = height, width
        heights.append(max(80, min(220, round(LEFT_WIDTH * height / width))))
    sheet = Image.new("RGB", (WIDTH, 165 + sum(h + 85 for h in heights)), PAPER)
    draw = ImageDraw.Draw(sheet)
    draw.rectangle((0, 0, WIDTH, 102), fill=HEADER)
    draw.rectangle((0, 100, WIDTH, 103), fill="#d4aa60")
    draw.text((MARGIN, 8), "Tapestry Heights", font=font("georgia.ttf", 46), fill="#fff1d2")
    draw.text((MARGIN, 71), "ORIGINAL ZONE   /   REFINED ALBEDO", font=font("segoeuib.ttf", 15), fill="#e2bb79")
    draw.text((WIDTH-MARGIN, 73), title, font=font("georgia.ttf", 26), fill="#f7e9d4", anchor="rs")
    draw.text((MARGIN, 120), "SELECTED TILE", font=font("segoeuib.ttf", 15), fill=MUTED)
    draw.text((RIGHT_X, 120), "REPEAT PREVIEW", font=font("segoeuib.ttf", 15), fill=MUTED)
    y = 154
    for row, h in zip(materials, heights):
        stem, kind = row["id"], row["repeat"]
        tile = load_tile(stem)
        accent = load_tile("1A-inlay") if kind == "floor" else None
        dims = f"{tile.width} × {tile.height} px"
        if kind == "y":
            tile = tile.transpose(Image.Transpose.ROTATE_90)
        draw.text((MARGIN, y), stem, font=font("segoeuib.ttf", 23), fill=ACCENT)
        draw.text((MARGIN+62, y), row["name"], font=font("segoeuib.ttf", 23), fill=INK)
        place_samples(sheet, accent if accent is not None else tile, 1, 1,
                      MARGIN, y+37, LEFT_WIDTH, h)
        cols, rows = REPEATS[kind]
        place_samples(sheet, tile, cols, rows, RIGHT_X, y+37, RIGHT_WIDTH, h, accent)
        note = {
            "floor": "Open cloth layout · three flowers across twelve panels",
            "x": "Three end-to-end repeats",
            "y": "Three lengths along the runner",
            "xy": "Three across, two down",
            "module": "Three complete sail panels",
        }[kind]
        draw.text((MARGIN, y+42+h), dims, font=font("segoeui.ttf", 15), fill=MUTED)
        draw.text((RIGHT_X, y+42+h), note, font=font("segoeui.ttf", 15), fill=MUTED)
        y += h + 85
        if row is not materials[-1]:
            draw.line((MARGIN, y-10, WIDTH-MARGIN, y-10), fill=RULE)
    sheet.save(ROOT / file, optimize=True)


if __name__ == "__main__":
    palette = json.loads((ROOT / "materials.json").read_text(encoding="utf-8"))
    for heading, filename, roles in BOARDS:
        compose(heading, filename, [entry for entry in palette if int(entry["id"][:-1]) in roles])
