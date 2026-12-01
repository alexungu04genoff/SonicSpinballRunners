"""Lay out the original Godot albedo sketches at matching scales for a material vote."""
from functools import lru_cache
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont


ROOT = Path(__file__).resolve().parent
PAPER = "#f4f0e5"
INK = "#263e35"
SECONDARY = "#566358"
COPPER = "#98562f"
RULE = "#c8ccba"
HEADER = "#243e35"
WIDTH = 1240
MARGIN = 36
GAP = 26
SAMPLE = (WIDTH - 2 * MARGIN - GAP) // 2
COLUMNS = (MARGIN, MARGIN + SAMPLE + GAP)

# Paired samples share a height and a physical repeat scale within each role.
ROWS = {
    1: ("Lower playable floor", "Sage flags with noon pins", "Fan-cut limestone paving",
        "Subtle", "Shallow joints keep the broad playing surface quiet.", 163),
    2: ("Lower floor border", "Bronze minute scale", "Glazed irrigation curb",
        "Beveled", "Small bevels define the ruler edge or the lip of the water channel.", 82),
    3: ("Vertical structural walls", "Hour stones IX–XII", "Aqueduct with a waterline",
        "Faceted", "Broad recesses give the numerals and arch stones depth at a distance.", 162),
    4: ("Wall ledge and transition cap", "Copper drip lip with patina", "Limestone with dovetail clamps",
        "Beveled", "The cap needs a narrow edge where the wall meets the terrace.", 82),
    5: ("Upper playable surfaces", "Sage terrace with leaf inlays", "Octagonal stone with green inserts",
        "Subtle", "Flush inlays let the upper terrace read as playable stone.", 163),
    6: ("Upper floor border", "Linked bronze leaf hands", "Radial planter coping",
        "Beveled", "Shallow dividers separate the horizontal rim from the wall cap below.", 82),
    7: ("Ramp deck", "Celadon track with copper runners", "Curved ceramic staves",
        "Subtle", "Slightly recessed joints can follow the bank without breaking up the lane.", 155),
    8: ("Ramp railguard", "Cast leaf-vein rail", "Folded verdigris with copper straps",
        "Beveled", "A raised lip and cast or strapped metal edges make the guard readable in motion.", 82),
    9: ("Observatory and botanical architecture", "Armillary arcade", "Leaf-shaped glazing",
        "Faceted", "Strong pavilion ribs and window frames hold their shape in the distance.", 185),
    10: ("Bronze and verdigris clockwork", "Calibrated leaf-hand dial", "Eight-petal escapement",
         "Hybrid", "The rim and hub need depth while the face markings stay flat.", 165),
    11: ("Roots and woody structures", "Twisted plum flutes", "Russet bark with branch eyes",
         "Faceted", "Broad wood planes belong on the root silhouette, with knots in the surface.", 155),
    12: ("Foliage and flower clusters", "Coral lilies in jade rosettes", "Amber spires over fern fans",
         "Faceted", "Layered leaf and petal planes give each planting a readable outline.", 170),
}


@lru_cache(maxsize=None)
def font(name, size):
    return ImageFont.truetype(name, size)


def swatch(id_, height):
    with Image.open(ROOT / "swatches" / f"{id_}.png") as file:
        tile = file.convert("RGB")
    # Show complete tile height. Repeat horizontally at its original aspect.
    # Center the repeat so both joins can be reviewed at the same scale.
    tile = tile.resize((round(tile.width * height / tile.height), height), Image.Resampling.LANCZOS)
    sample = Image.new("RGB", (SAMPLE, height))
    origin = (SAMPLE - tile.width) // 2
    while origin > 0:
        origin -= tile.width
    for x in range(origin, SAMPLE, tile.width):
        sample.paste(tile, (x, 0))
    return sample


def board(section, ids, filename):
    height = 122 + sum(126 + ROWS[i][-1] for i in ids) + 10
    sheet = Image.new("RGB", (WIDTH, height), PAPER)
    d = ImageDraw.Draw(sheet)
    d.rectangle((0, 0, WIDTH, 102), fill=HEADER)
    d.rectangle((0, 100, WIDTH, 103), fill="#be8757")
    d.text((MARGIN, 8), "Meridian Garden", font=font("georgia.ttf", 46), fill="#fff5df")
    d.text((MARGIN + 1, 69), "ORIGINAL ZONE ERA   /   PHASE 1 MATERIAL CHOICES",
           font=font("segoeuib.ttf", 15), fill="#c6d6be")
    d.text((WIDTH - MARGIN, 67), section, font=font("segoeui.ttf", 22), fill="#edd0a3", anchor="rs")
    y = 120
    for i in ids:
        title, a, b, treatment, reason, art_h = ROWS[i]
        d.text((MARGIN, y), f"{i:02}", font=font("segoeuib.ttf", 26), fill=COPPER)
        d.text((MARGIN + 53, y), title, font=font("segoeuib.ttf", 26), fill=INK)
        d.text((WIDTH - MARGIN, y + 22), f"{i}C   Current · N/A",
               font=font("segoeui.ttf", 18), fill=SECONDARY, anchor="rs")
        for x, letter, label in zip(COLUMNS, "AB", (a, b)):
            d.text((x, y + 44), f"{i}{letter}", font=font("segoeuib.ttf", 19), fill=COPPER)
            d.text((x + 48, y + 44), label, font=font("segoeui.ttf", 19), fill=INK)
            sheet.paste(swatch(f"{i}{letter}", art_h), (x, y + 76))
            d.rectangle((x, y + 76, x + SAMPLE - 1, y + 76 + art_h - 1), outline="#788275", width=1)
        d.text((MARGIN, y + 83 + art_h), f"{treatment}   ·   {reason}", font=font("segoeui.ttf", 16),
               fill=SECONDARY)
        y += 126 + art_h
        if i != ids[-1]:
            d.line((MARGIN, y - 10, WIDTH - MARGIN, y - 10), fill=RULE, width=1)
    sheet.save(ROOT / filename, optimize=True)


if __name__ == "__main__":
    board("Ground, water and masonry", (1, 2, 3, 4), "01-ground-and-masonry.png")
    board("Terraces, ramps and rails", (5, 6, 7, 8), "02-terraces-and-ramps.png")
    board("Observatory, roots and flowers", (9, 10, 11, 12), "03-observatory-and-garden.png")
