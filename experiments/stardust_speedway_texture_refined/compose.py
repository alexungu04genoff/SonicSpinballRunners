"""Pair each selected albedo with a repeat assembled from that exact PNG."""
import json
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFont, ImageOps


HERE = Path(__file__).resolve().parent
PICKS = json.loads((HERE.parent / "stardust_speedway_texture_choices" / "selections.json").read_text())
WIDTH, MARGIN, LEFT, RIGHT = 1184, 36, 370, 700
RIGHT_X = WIDTH - MARGIN - RIGHT
PAPER, INK, NAVY, GOLD = "#f5f2eb", "#21263b", "#1a2035", "#f0c67b"
MUTED, RULE = "#505569", "#cfcac1"


def font(size, bold=False):
    return ImageFont.truetype("segoeuib.ttf" if bold else "segoeui.ttf", size)


def image(name):
    with Image.open(HERE / name) as src:
        return src.convert("RGB")


def place(board, art, left, top, width, height):
    scaled = ImageOps.contain(art, (width, height), Image.Resampling.LANCZOS)
    board.paste(scaled, (left + (width-scaled.width)//2, top + (height-scaled.height)//2))


def repeat(tile, nx, ny):
    art = Image.new("RGB", (nx*tile.width, ny*tile.height))
    for y in range(ny):
        for x in range(nx):
            art.paste(tile, (x*tile.width, y*tile.height))
    return art


def lamp_preview(board, y):
    post = image("10B-post.png")
    bg = post.getpixel((0, 0))
    bounds = ImageChops.difference(post, Image.new("RGB", post.size, bg)).convert("L")
    x0, y0, x1, y1 = bounds.point(lambda p: 255 if p > 17 else 0).getbbox()
    full = post.crop((x0-12, y0-9, x1+12, y1+9))
    head = post.crop((x0-13, y0-10, x1+13, y0+round((y1-y0)*0.43)))
    panel = Image.new("RGB", (WIDTH-2*MARGIN, 168), bg)
    place(panel, full, 40, 4, LEFT-80, 160)
    place(panel, head, RIGHT_X-MARGIN, 0, RIGHT, 168)
    board.paste(panel, (MARGIN, y))


def sheet(rows, title, filename):
    heights = []
    for row in rows:
        w, h = row["size"]
        nx, ny = row["repeat"]
        # Show short edge strips at their natural proportions; keep square floor samples readable.
        height = min(217, round(max(LEFT*h/w, RIGHT*ny*h/(nx*w))))
        heights.append(height)
    total = 152 + sum(h+86+(180 if row["id"] == "10B" else 0) for h, row in zip(heights, rows))
    board = Image.new("RGB", (WIDTH, total), PAPER)
    d = ImageDraw.Draw(board)
    d.rectangle((0, 0, WIDTH, 95), fill=NAVY)
    d.rectangle((0, 95, WIDTH, 98), fill=GOLD)
    d.text((MARGIN, 6), "Stardust Speedway", font=font(40, True), fill="#fcf5e6")
    d.text((MARGIN+2, 60), "PHASE 2   /   SELECTED ALBEDOS", font=font(14, True), fill="#b9c9de")
    d.text((WIDTH-MARGIN, 45), title, font=font(23), fill=GOLD, anchor="rm")
    d.text((MARGIN, 110), "SINGLE TILE", font=font(15, True), fill=MUTED)
    d.text((RIGHT_X, 110), "REPEAT PREVIEW", font=font(15, True), fill=MUTED)
    y = 143
    for row, height in zip(rows, heights):
        tile = image(f'albedos/{row["id"]}.png')
        nx, ny = row["repeat"]
        d.line((MARGIN, y-4, WIDTH-MARGIN, y-4), fill=RULE)
        d.text((MARGIN, y+5), row["id"], font=font(23, True), fill="#81582b")
        d.text((MARGIN+62, y+4), row["name"], font=font(24, True), fill=INK)
        d.text((WIDTH-MARGIN, y+21), f"{tile.width} × {tile.height} px    /    {nx} × {ny} repeats",
               font=font(16), fill=MUTED, anchor="rm")
        art_y = y+51
        place(board, tile, MARGIN, art_y, LEFT, height)
        place(board, repeat(tile, nx, ny), RIGHT_X, art_y, RIGHT, height)
        if row["id"] == "10B":
            lamp_preview(board, art_y+height+12)
            y += 180
        y += height+86
    board.save(HERE / filename, optimize=True)


if __name__ == "__main__":
    sheet(PICKS[:4], "Ground and structure", "01-ground-and-structure.png")
    sheet(PICKS[4:8], "Upper track and ramps", "02-upper-track-and-ramps.png")
    sheet(PICKS[8:], "City, lamps and skyline", "03-city-lamps-and-skyline.png")
