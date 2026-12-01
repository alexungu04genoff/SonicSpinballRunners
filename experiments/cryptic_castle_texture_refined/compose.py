"""Assemble the selected albedos and the real Godot slot renders into review sheets."""
import json
import tempfile
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFont, ImageOps


ROOT = Path(__file__).resolve().parent
RENDERS = Path(tempfile.gettempdir()) / "cryptic-castle-art-review"
CHOICES = json.loads((ROOT.parent / "cryptic_castle_texture_choices/materials.json").read_text())
PICKS = "1A 2A 3A 4B 5A 6B 7B 8A 9B 10B 11A 12A 13A".split()
TIERS = {
    "Small": ["votive_cluster", "winged_headstone", "witchfire_bowl"],
    "Medium": ["thorn_lantern", "pumpkin_lantern", "chained_sarcophagus", "spider_seal"],
    "Big": ["crypt_chapel", "drawbridge_winch", "graveyard_yew"],
    "Landmark": ["watchfire_belfry", "pumpkin_mouth_gate", "lantern_keep"],
}
PAPER, INK, SOFT = "#f4ecdf", "#30282a", "#6e615b"
RED, GOLD, DARK = "#823b36", "#efbd75", "#30232c"


def title(draw, xy, text, size, color, family="segoeui.ttf"):
    draw.text(xy, text, font=ImageFont.truetype(family, size), fill=color)


def header(image, heading):
    draw = ImageDraw.Draw(image)
    draw.rectangle((0, 0, image.width, 98), fill=DARK)
    title(draw, (32, 13), "CRYPTIC CASTLE", 15, GOLD, "segoeuib.ttf")
    title(draw, (30, 34), heading, 39, "#fff0de", "georgia.ttf")
    draw.rectangle((0, 97, image.width, 99), fill="#c38552")


def decor():
    sheet = Image.new("RGB", (1456, 1165), PAPER)
    header(sheet, "Castle decor")
    draw = ImageDraw.Draw(sheet)
    dims = json.loads((RENDERS / "dimensions.json").read_text())
    for row, (tier, props) in enumerate(TIERS.items()):
        top = 125 + 256 * row
        title(draw, (32, top + 64), tier, 31, RED, "georgia.ttf")
        title(draw, (34, top + 108), f"{len(props)} props", 19, SOFT)
        key = "large" if tier == "Big" else tier.lower()
        cell_width = 1190 // len(props)
        for i, prop in enumerate(props):
            x = 225 + i * cell_width
            width = cell_width - 12
            with Image.open(RENDERS / (prop + ".png")) as photo:
                # All props in a tier keep the same orthographic scale.
                portrait = ImageOps.pad(photo.convert("RGB"), (width, 171),
                                        method=Image.Resampling.LANCZOS, color=photo.getpixel((0, 0))[:3])
            sheet.paste(portrait, (x, top))
            title(draw, (x + 2, top + 177), prop.replace("_", " ").capitalize(), 19, INK, "segoeuib.ttf")
            w, h, d = dims[key]["castle"][prop]
            title(draw, (x + 2, top + 204), f"{w:.2f} × {h:.2f} × {d:.2f}", 16, SOFT)
        draw.line((32, top + 240, 1422, top + 240), fill="#cdbdac")
    title(draw, (32, 1137), "Width × height × depth in Godot units at authored slot scale 1.", 16, SOFT)
    sheet.save(ROOT / "decor-by-size.png", optimize=True)


def matching_tile(image, target, repeats, single=False):
    width, height = target
    panel = Image.new("RGB", target, "#39333e")
    if single:
        thumb = ImageOps.contain(image, target, Image.Resampling.LANCZOS)
        panel.paste(thumb, ((width-thumb.width)//2, (height-thumb.height)//2), thumb)
        return panel
    # A centered 2×2 repeat keeps the crossing of the seams visible.
    tile_h = round(height / repeats)
    tile_w = round(image.width * tile_h / image.height)
    tile = image.resize((tile_w, tile_h), Image.Resampling.LANCZOS)
    x0 = (width // 2) % tile.width - tile.width
    y0 = 0 if repeats == 1 else (height // 2) % tile.height - tile.height
    for y in range(y0, height, tile.height):
        for x in range(x0, width, tile.width):
            panel.paste(tile, (x, y), tile)
    return panel


def materials(heading, ids, name):
    width, row_h = 1300, 125
    has_glow = "6B" in ids
    image = Image.new("RGB", (width, 152 + row_h*len(ids) + (177 if has_glow else 5)), PAPER)
    header(image, heading)
    draw = ImageDraw.Draw(image)
    title(draw, (390, 111), "FULL PANEL", 15, RED, "segoeuib.ttf")
    title(draw, (728, 111), "REPEAT STUDY", 15, RED, "segoeuib.ttf")
    for i, choice in enumerate(ids):
        row = CHOICES[int(choice[:-1]) - 1]
        top = 148 + i*row_h
        title(draw, (30, top + 3), choice, 25, RED, "georgiab.ttf")
        title(draw, (91, top + 3), row["role"], 22, INK, "segoeuib.ttf")
        title(draw, (91, top + 41), row[choice[-1].lower()], 16, SOFT)
        with Image.open(ROOT / "swatches" / f"{choice}.png") as file:
            tile = file.convert("RGBA")
        image.paste(matching_tile(tile, (308, 103), 1, True), (390, top))
        if choice == "7B":
            tile = tile.transpose(Image.Transpose.ROTATE_90)
        if choice == "13A":
            # The moon occurs once around the sky. Show the clouds across the seam.
            tiled = ImageChops.offset(tile, tile.width//2, 0)
            sample = tiled.resize((540, 103), Image.Resampling.LANCZOS)
        else:
            repeats = 2 if choice in ("1A","3A","5A") else 1
            sample = matching_tile(tile, (540,103), repeats)
        image.paste(sample, (728, top))
        draw.line((30, top + 114, width-32, top+114), fill="#cdbdac")
    if has_glow:
        top = 148 + row_h*len(ids)
        title(draw, (32, top + 33), "6B in the courtyard", 25, INK, "georgia.ttf")
        title(draw, (32, top + 76), "Orange apertures with an iron divider.", 17, SOFT)
        with Image.open(RENDERS/"ember-slots.png") as photograph:
            crop = photograph.crop((120, 410, 1330, 638))
            image.paste(ImageOps.fit(crop, (878,153), Image.Resampling.LANCZOS), (390,top))
    image.save(ROOT/name, optimize=True)


if __name__ == "__main__":
    decor()
    materials("Causeway & upper court", PICKS[:6], "materials-01-courts.png")
    materials("Drawbridge & haunted keep", PICKS[6:], "materials-02-keep.png")
