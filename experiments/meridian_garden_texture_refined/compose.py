"""Compose review plates from the exported Meridian Garden albedos."""
import json
from functools import lru_cache
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parent
MATERIALS = json.loads((ROOT / "materials.json").read_text(encoding="utf-8"))
PAPER = "#f4f0e5"
PINE = "#233e35"
MUTED = "#586a5d"
COPPER = "#985c37"
RULE = "#c7caba"
WIDTH = 1240
MARGIN = 38
GUTTER = 28
LEFT = 440
RIGHT = WIDTH - 2 * MARGIN - GUTTER - LEFT
RIGHT_X = MARGIN + LEFT + GUTTER
ROLES = [
    "Lower floor", "Lower border", "Structural wall", "Wall ledge",
    "Upper floor", "Upper border", "Ramp deck", "Ramp railguard",
    "Observatory facade", "Clockwork", "Roots", "Foliage and flowers",
]
SECTIONS = [
    ("Ground and masonry", "01-ground-and-masonry.png"),
    ("Terraces and ramps", "02-terraces-and-ramps.png"),
    ("Observatory and garden", "03-observatory-and-garden.png"),
]


@lru_cache(maxsize=None)
def font(family, px):
    return ImageFont.truetype(family, px)


def fit(tile, width, height):
    scale = min(width / tile.width, height / tile.height)
    return tile.resize((round(tile.width * scale), round(tile.height * scale)), Image.Resampling.LANCZOS)


def paste_centered(sheet, img, x, y, width, height):
    left = x + (width - img.width) // 2
    top = y + (height - img.height) // 2
    sheet.paste(img, (left, top))
    ImageDraw.Draw(sheet).rectangle(
        (left - 1, top - 1, left + img.width, top + img.height), outline="#838d7c"
    )


def repeat_sample(tile, across, down, height):
    # Resize one full period first so the preview never inserts a gap or a clipped end.
    period = fit(tile, RIGHT // across, height // down)
    result = Image.new("RGB", (period.width * across, period.height * down))
    for row in range(down):
        for col in range(across):
            result.paste(period, (col * period.width, row * period.height))
    return result


def sheet_for(section, filename, start):
    group = MATERIALS[start:start + 4]
    heights = [
        284 if m["repeat"] == "xy" else round(LEFT * m["height"] / m["width"])
        for m in group
    ]
    sheet = Image.new("RGB", (WIDTH, 156 + sum(88 + h for h in heights)), PAPER)
    d = ImageDraw.Draw(sheet)
    d.rectangle((0, 0, WIDTH, 102), fill=PINE)
    d.rectangle((0, 99, WIDTH, 102), fill="#bd895a")
    d.text((MARGIN, 8), "Meridian Garden", font=font("georgia.ttf",45), fill="#fcf3dc")
    d.text((MARGIN, 68), "ORIGINAL ZONE ERA    /    REFINED ALBEDO", font=font("segoeuib.ttf",15), fill="#c6d6be")
    d.text((WIDTH - MARGIN, 64), section, font=font("segoeui.ttf",24), fill="#ecd3a9", anchor="rs")
    d.text((MARGIN, 116), "SINGLE TILE", font=font("segoeuib.ttf", 15), fill=MUTED)
    d.text((RIGHT_X, 116), "TILED AT A SMALLER SCALE", font=font("segoeuib.ttf", 15), fill=MUTED)
    y = 154
    for i, (m, height) in enumerate(zip(group, heights)):
        role = ROLES[start + i]
        with Image.open(ROOT / "swatches" / (m["id"] + ".png")) as art:
            tile = art.convert("RGB")
        across, down = (4, 2) if m["repeat"] == "xy" else (2, 1)
        d.text((MARGIN, y), m["id"], font=font("segoeuib.ttf", 26), fill=COPPER)
        d.text((MARGIN + 67, y), m["name"], font=font("segoeuib.ttf", 26), fill=PINE)
        d.text((WIDTH - MARGIN, y + 23), role, font=font("segoeui.ttf", 19), fill=MUTED, anchor="rs")
        preview = repeat_sample(tile, across, down, height)
        paste_centered(sheet, fit(tile, LEFT, height), MARGIN, y + 42, LEFT, height)
        paste_centered(sheet, preview, RIGHT_X, y + 42, RIGHT, height)
        d.text((MARGIN, y + height + 49), f'{tile.width} × {tile.height} px', font=font("segoeui.ttf",15), fill=MUTED)
        d.text((RIGHT_X, y + height + 49), f'{across} × {down} repeats', font=font("segoeui.ttf",15), fill=MUTED)
        y += height + 88
        if i < 3:
            d.line((MARGIN, y - 10, WIDTH - MARGIN, y - 10), fill=RULE)
    sheet.save(ROOT / filename, optimize=True)


if __name__ == "__main__":
    for number, (section, filename) in enumerate(SECTIONS):
        sheet_for(section, filename, number * 4)
