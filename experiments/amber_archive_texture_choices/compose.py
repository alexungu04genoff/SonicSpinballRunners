"""Lay out matching-scale albedo studies for the Amber Archive material vote."""
from functools import lru_cache
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont


ROOT = Path(__file__).resolve().parent
WIDTH, MARGIN, GAP = 1240, 38, 24
SAMPLE = (WIDTH - 2 * MARGIN - GAP) // 2
PAPER, INK, RUST = "#f4ead8", "#362e2c", "#8a4228"
RULE, MUTED = "#c8baa5", "#645950"

# Height is shared by the two samples so the repeat reads at the same scale.
ROWS = {
    1: ("Lower playable floor", "Offset sandstone flags", "Diagonal flags with clay inserts",
        "Subtle", "Shallow joints keep the rolling lane easy to follow.", 138),
    2: ("Lower floor border", "Paired quarry cuts", "Oxide lozenge curb",
        "Beveled", "A narrow stone lip frames the edge of the course.", 70),
    3: ("Canyon wall", "Horizontal iron beds", "Folded sediment bands",
        "Faceted", "The broad beds can step out from the cliff face.", 148),
    4: ("Ledge and transition cap", "Ivory drip course", "Pale keys in red coping",
        "Beveled", "The overhang and its underside need distinct planes.", 70),
    5: ("Upper playable floor", "Limestone with a shell impression", "Clipped flags with clay corners",
        "Subtle", "Keep both the fossil impression and the corner inserts flush.", 145),
    6: ("Upper floor border", "Woven limestone diamonds", "Oxide band with ivory ties",
        "Beveled", "A shallow cut defines the band on the horizontal rim.", 70),
    7: ("Ramp deck", "Excavation planks", "Sandstone with russet runners",
        "Subtle", "Lengthwise runners follow the curve without breaking up the lane.", 148),
    8: ("Ramp railguard", "Bound timber with pale pegs", "Oxide-capped limestone",
        "Beveled", "Caps and bindings should catch the edge of the light.", 72),
    9: ("Archive facade", "Recessed reading arcade", "Framed ammonite relief",
        "Hybrid", "The opening or display recess needs depth at gameplay distance.", 158),
    10: ("Fossil-bearing amber", "Dragonfly in resin", "Fern frond in resin",
         "Hybrid", "Smooth resin encloses a flat, dark specimen.", 142),
    11: ("Fossil ivory", "Long rib flutes", "Cut bone growth rings",
         "Subtle", "Fine lines follow the bone or wrap across its cut end.", 112),
    12: ("Scaffold and bridge timber", "Sawn survey beams", "Mineralized trunk grain",
         "Faceted", "Beam edges and split trunk faces supply the broad planes.", 118),
    13: ("Archive banner", "Ivory ammonite on madder", "Fern on undyed canvas",
         "None", "The emblem is a flat pigment on cloth.", 158),
    14: ("Dry canyon scrub", "Low cycad fans", "Dry branching seed heads",
         "Faceted", "Broad blades and seed heads hold their silhouette at a distance.", 150),
    15: ("Exposed sapphire", "Tall split prisms", "Low radial seam",
         "Faceted", "Each blue face follows a distinct plane of the outcrop.", 158),
}
BOARDS = (
    ("Quarry floor and cliff", range(1, 5), "01-quarry-floor-and-cliff.png"),
    ("Terraces and ramps", range(5, 9), "02-terraces-and-ramps.png"),
    ("Archive and specimens", range(9, 13), "03-archive-and-specimens.png"),
    ("Banners, scrub and sapphire", range(13, 16), "04-banners-scrub-and-sapphire.png"),
)


@lru_cache(maxsize=None)
def font(name, size):
    return ImageFont.truetype(name, size)


def sample(image_id, height):
    with Image.open(ROOT / "swatches" / f"{image_id}.png") as file:
        width = round(file.width * height / file.height)
        tile = file.convert("RGB").resize((width, height), Image.Resampling.LANCZOS)
    sample_strip = Image.new("RGB", (SAMPLE, height))
    start = ((SAMPLE - width) // 2) % width - width
    for left in range(start, SAMPLE, width):
        sample_strip.paste(tile, (left, 0))
    return sample_strip


def board(title, row_ids, filename):
    height = 145 + sum(110 + ROWS[i][-1] for i in row_ids)
    sheet = Image.new("RGB", (WIDTH, height), PAPER)
    d = ImageDraw.Draw(sheet)
    d.rectangle((0, 0, WIDTH, 105), fill="#392f32")
    d.rectangle((0, 103, WIDTH, 106), fill="#bf8750")
    d.text((MARGIN, 8), "Amber Archive", font=font("georgia.ttf", 46), fill="#fff1d2")
    d.text((MARGIN + 1, 72), "ORIGINAL ZONE   /   MATERIAL VOTE", font=font("segoeuib.ttf", 15), fill="#efc283")
    d.text((WIDTH - MARGIN, 76), title, font=font("georgia.ttf", 24), fill="#f3e5d3", anchor="rs")
    y = 124
    for i in row_ids:
        role, a, b, treatment, reason, h = ROWS[i]
        d.text((MARGIN, y), f"{i:02}", font=font("segoeuib.ttf", 24), fill=RUST)
        d.text((MARGIN + 51, y), role, font=font("segoeuib.ttf", 24), fill=INK)
        d.text((WIDTH - MARGIN, y + 22), f"{i}C   Current · N/A", font=font("segoeui.ttf", 16), fill=MUTED, anchor="rs")
        for x, letter, name in zip((MARGIN, MARGIN + SAMPLE + GAP), "AB", (a, b)):
            d.text((x, y + 36), f"{i}{letter}", font=font("segoeuib.ttf", 18), fill=RUST)
            d.text((x + 45, y + 36), name, font=font("segoeui.ttf", 18), fill=INK)
            sheet.paste(sample(f"{i}{letter}", h), (x, y + 65))
            d.rectangle((x, y + 65, x + SAMPLE - 1, y + 64 + h), outline=RULE)
        d.text((MARGIN, y + h + 72), f"{treatment}   ·   {reason}", font=font("segoeui.ttf", 16), fill=MUTED)
        y += h + 110
        if i != row_ids[-1]:
            d.line((MARGIN, y - 9, WIDTH - MARGIN, y - 9), fill=RULE)
    sheet.save(ROOT / filename, optimize=True)


if __name__ == "__main__":
    for section in BOARDS:
        board(*section)
