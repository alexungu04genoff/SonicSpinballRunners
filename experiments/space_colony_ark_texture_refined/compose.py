"""Place the refined albedos beside exact repeats and compare three fixed-camera light studies."""
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont


HERE = Path(__file__).resolve().parent
WIDTH = 1152
PAPER, INK, MUTED, LINE = "#f5f2ed", "#222438", "#53576b", "#cbc8c8"
ACCENT = "#625673"
ROWS = [
    ("1A", "Milled lilac floor plates", (5, 2)),
    ("2A", "Rose chevron curb", (3, 1)),
    ("3A", "Violet iris bulkheads", (3, 1)),
    ("4A", "Violet cap and teal sill", (3, 1)),
    ("5A", "Octagonal service hatches", (5, 2)),
    ("6A", "Amber upper-deck lamps", (3, 1)),
    ("7B", "Transverse ramp treads", (5, 2)),
    ("8B", "Cyan ramp railguards", (3, 1)),
    ("9A", "Amber cabin window banks", (3, 1)),
    ("10B", "Bedded asteroid rock", (5, 2)),
    ("11B", "Earth below the station", (1, 1)),
]
LIGHTS = [
    ("earthrise", "Earthrise", "Blue Earthlight fills the hull shadows beneath a pale sun."),
    ("station_eclipse", "Station Eclipse", "A dim blue key leaves the amber windows and cyan guards prominent."),
    ("solar_transit", "Solar Transit", "Low amber sunlight crosses the decks and leaves violet shadows on the hull."),
]


def font(size, bold=False):
    return ImageFont.truetype("segoeuib.ttf" if bold else "segoeui.ttf", size)


def load_image(path):
    with Image.open(path) as image:
        return image.convert("RGB")


def header(board, title, subtitle):
    d = ImageDraw.Draw(board)
    d.rectangle((0, 0, WIDTH, 93), fill="#252638")
    d.text((38, 9), "Space Colony ARK", font=font(40, True), fill="#faf6f0")
    d.text((40, 61), subtitle, font=font(16), fill="#c5c7da")
    d.text((WIDTH-38, 39), title, anchor="rm", font=font(22), fill="#f0c977")


def tile_views(board, tile, count, y, area):
    """Fit a complete tile on the left. Repeat identical pixels at one scale on the right."""
    layouts = ((38, 356, 1, 1), (420, 694, *count))
    for x, width, nx, ny in layouts:
        box_height = area - 4
        size = min(width/(nx*tile.width), box_height/(ny*tile.height))
        thumb = tile.resize((round(tile.width*size), round(tile.height*size)), Image.Resampling.LANCZOS)
        repeat_width, repeat_height = nx*thumb.width, ny*thumb.height
        start_x, start_y = x+(width-repeat_width)//2, y+(area-repeat_height)//2
        for j in range(ny):
            for i in range(nx):
                board.paste(thumb, (start_x+i*thumb.width, start_y+j*thumb.height))


def material_sheet(rows, section, filename):
    tiles = [load_image(HERE/"albedos"/f"{id_}.png") for id_, _, _ in rows]
    heights = []
    for (id_, _, _), tile in zip(rows, tiles):
        if id_ == "11B":
            heights.append(395)
        elif tile.width == tile.height:
            heights.append(218)
        else:
            heights.append(170 if tile.height > 128 else 80)
    board = Image.new("RGB", (WIDTH, 128+sum(h+94 for h in heights)), PAPER)
    header(board, section, "Phase 2   /   Refined albedos")
    d = ImageDraw.Draw(board)
    y = 112
    for (id_, name, count), tile, area in zip(rows, tiles, heights):
        d.text((38, y), id_, font=font(23, True), fill=ACCENT)
        d.text((104, y-1), name, font=font(24, True), fill=INK)
        d.text((1114, y+8), f"{tile.width} × {tile.height}", font=font(17), fill=MUTED, anchor="ra")
        d.text((38, y+37), "Single backdrop" if id_ == "11B" else "Single tile", font=font(16), fill=MUTED)
        if id_ == "11B":
            board.paste(tile.resize((1076, 395), Image.Resampling.LANCZOS), (38, y+61))
        else:
            d.text((420, y+37), f"Repeat   {count[0]} × {count[1]}", font=font(16), fill=MUTED)
            tile_views(board, tile, count, y+59, area)
        y += area+94
        if id_ != rows[-1][0]:
            d.line((38, y-13, 1114, y-13), fill=LINE)
    board.save(HERE/filename, optimize=True)


def lighting_sheet():
    frames = [load_image(HERE/"atmospheres"/f"{id_}.png") for id_, _, _ in LIGHTS]
    w = WIDTH - 76
    h = round(frames[0].height * w / frames[0].width)
    board = Image.new("RGB", (WIDTH, 138+3*(h+75)), PAPER)
    header(board, "Atmosphere variants", "Fixed-camera material study   /   The same albedos in each view")
    d = ImageDraw.Draw(board)
    for index, ((_, title, description), frame) in enumerate(zip(LIGHTS, frames)):
        y = 109+index*(h+75)
        d.text((38, y), title, font=font(24, True), fill=INK)
        d.text((38, y+32), description, font=font(17), fill=MUTED)
        board.paste(frame.resize((w, h), Image.Resampling.LANCZOS), (38, y+60))
    board.save(HERE/"04-atmospheres.jpg", quality=94, subsampling=0, optimize=True)


if __name__ == "__main__":
    material_sheet(ROWS[:4], "Lower deck and hull", "01-lower-deck.png")
    material_sheet(ROWS[4:8], "Upper deck and ramps", "02-upper-deck.png")
    material_sheet(ROWS[8:], "Exterior and orbit", "03-exterior.png")
    lighting_sheet()
