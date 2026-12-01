"""Pair each selected albedo with an uninterrupted repeat of that same PNG."""

import json
from functools import lru_cache
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont


ROOT = Path(__file__).resolve().parent
MATERIALS = json.loads((ROOT / "materials.json").read_text(encoding="utf-8"))
SECTIONS = (
    ("Kiln court", "01-kiln-court.png", ("1B", "2A", "3A", "3B", "4A")),
    ("Terraces and ramps", "02-terraces-and-ramps.png", ("5A", "6B", "7A", "8B")),
    ("The glassworks", "03-glassworks.png", ("9A", "10B", "11A", "12A", "13A")),
)
W = 1160
LEFT_X, LEFT_W = 36, 362
RIGHT_X, RIGHT_W = 444, 680
PAPER, INK, COPPER = "#f6f3eb", "#263346", "#975731"
MUTED, RULE = "#576373", "#c5c6bf"


@lru_cache(maxsize=None)
def font(name, size):
    return ImageFont.truetype(name, size)


def swatch(row):
    with Image.open(ROOT / "swatches" / (row["id"] + ".png")) as file:
        image = file.convert("RGBA")
    backing = Image.new("RGBA", image.size, "#303f51")
    return Image.alpha_composite(backing, image).convert("RGB")


def panel(sheet, image, x, y, width, height, across=1, down=1):
    scale = min(width / (across * image.width), height / (down * image.height))
    period = image.resize((round(image.width * scale), round(image.height * scale)), Image.Resampling.LANCZOS)
    left = x + (width - across * period.width) // 2
    top = y + (height - down * period.height) // 2
    for row in range(down):
        for col in range(across):
            sheet.paste(period, (left + col * period.width, top + row * period.height))
    box = (left - 1, top - 1, left + across * period.width, top + down * period.height)
    ImageDraw.Draw(sheet).rectangle(box, outline="#8b9091")


def board(title, filename, ids):
    rows = [r for r in MATERIALS if r["id"] in ids]
    heights = [min(218, round(LEFT_W * r["height"] / r["width"])) for r in rows]
    sheet = Image.new("RGB", (W, 162 + sum(h + 82 for h in heights)), PAPER)
    d = ImageDraw.Draw(sheet)
    d.rectangle((0, 0, W, 103), fill=INK)
    d.rectangle((0, 101, W, 104), fill="#c58755")
    d.text((LEFT_X, 12), "ORIGINAL ERA   /   REFINED ALBEDO", font=font("segoeuib.ttf", 15), fill="#dbba8e")
    d.text((LEFT_X - 1, 36), "Prism Foundry", font=font("georgiab.ttf", 46), fill="#fff3db")
    d.text((W - 36, 65), title, anchor="rm", font=font("georgia.ttf", 28), fill="#fff3db")
    d.text((LEFT_X, 118), "SINGLE TILE", font=font("segoeuib.ttf", 16), fill=MUTED)
    d.text((RIGHT_X, 118), "REPEATED TILE", font=font("segoeuib.ttf", 16), fill=MUTED)
    y = 154
    for row, height in zip(rows, heights):
        d.line((LEFT_X, y - 5, W - 36, y - 5), fill=RULE)
        d.text((LEFT_X, y + 3), row["id"], font=font("segoeuib.ttf", 24), fill=COPPER)
        d.text((LEFT_X + 63, y + 3), row["name"], font=font("segoeuib.ttf", 24), fill=INK)
        image = swatch(row)
        across, down = (4, 2) if row["repeat"] == "xy" else (2, 1)
        panel(sheet, image, LEFT_X, y + 42, LEFT_W, height)
        panel(sheet, image, RIGHT_X, y + 42, RIGHT_W, height, across, down)
        d.text((LEFT_X, y + height + 49), f"{image.width} × {image.height} px", font=font("segoeui.ttf", 15), fill=MUTED)
        d.text((RIGHT_X, y + height + 49), f"{across} × {down} repeats", font=font("segoeui.ttf", 15), fill=MUTED)
        y += height + 82
    sheet.save(ROOT / filename, optimize=True)


if __name__ == "__main__":
    for section in SECTIONS:
        board(*section)
