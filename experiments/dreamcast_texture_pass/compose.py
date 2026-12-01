"""Assemble source-art review sheets; never modifies production textures."""
import json
import math
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "test-results/dreamcast-texture-review"
ENTRIES = json.loads((Path(__file__).parent / "materials.json").read_text())
FONT = ImageFont.truetype("C:/Windows/Fonts/arial.ttf", 16)
TITLE = ImageFont.truetype("C:/Windows/Fonts/arialbd.ttf", 24)


def place(board, path, x, y, width=226, height=198):
    image = Image.open(path).convert("RGBA")
    image.thumbnail((width, height))
    board.paste(image, (x + (width-image.width)//2, y + (height-image.height)//2), image)


for theme in dict.fromkeys(entry["theme"] for entry in ENTRIES):
    items = [entry for entry in ENTRIES if entry["theme"] == theme]
    board = Image.new("RGB", (1000, 60 + math.ceil(len(items)/4)*236), "#15202c")
    draw = ImageDraw.Draw(board)
    draw.text((14, 14), theme + " / DREAMCAST TEXTURE ART", font=TITLE, fill="white")
    for i, entry in enumerate(items):
        x, y = (i % 4)*250+12, (i // 4)*236+60
        target = entry.get("output", entry["source"])
        place(board, ROOT / "assets/textures/dreamcast" / target, x, y)
        draw.text((x, y+204), Path(target).stem, font=FONT, fill="white")
    board.save(OUT / (theme + "-new.png"))

samples = {
    "green_hill": ["1A", "3A"], "casino_night": ["floor", "9A"],
    "ice_cap": ["1A", "3A"], "rooftop_run": ["1A", "5A"],
    "aquarium_park": ["3B", "7B"], "egg_fleet": ["1B", "5D-red"],
}
board = Image.new("RGB", (1000, 1600), "#15202c")
draw = ImageDraw.Draw(board)
draw.text((16, 12), "SOURCE ART COMPARISON / original - Dreamcast pass", font=TITLE, fill="white")
for row, (theme, names) in enumerate(samples.items()):
    y = 60 + row*255
    draw.text((16, y), theme.replace("_", " ").title(), font=TITLE, fill="white")
    for j, name in enumerate(names):
        entry = next(e for e in ENTRIES if e["theme"] == theme and Path(e["source"]).stem == name)
        for column, base in enumerate(["assets/textures", "assets/textures/dreamcast"]):
            x = j*500 + column*250 + 12
            place(board, ROOT / base / entry["source"], x, y+33, 226, 195)
            draw.text((x, y+229), name + (" / original" if column == 0 else " / new"), font=FONT, fill="white")
board.save(OUT / "comparison.png")
