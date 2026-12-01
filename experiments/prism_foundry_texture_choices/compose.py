"""Lay out paired foundry albedos for the Original era material vote."""

from functools import lru_cache
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont


ROOT = Path(__file__).resolve().parent
WIDTH = 1232
MARGIN = 40
GUTTER = 24
SAMPLE = (WIDTH - 2 * MARGIN - GUTTER) // 2
HEADER = 120
PAPER = "#f6f3eb"
INK = "#263346"
MUTED = "#536172"
COPPER = "#995634"
RULE = "#c8c8c0"

# Section titles, file names and surface numbers follow the material ballot.
SECTIONS = (
    ("Kiln court", "01-kiln-court.png", (1, 2, 3, 4)),
    ("Terraces and ramps", "02-terraces-and-ramps.png", (5, 6, 7, 8)),
    ("The glassworks", "03-glassworks.png", (9, 10, 11, 12, 13)),
)

# The A and B pair for each role shares a height, orientation and repeat scale.
ROWS = {
    1: ("Lower playable floor", "Sweep-inlaid slate", "Octagonal kiln pavers",
        "Subtle", "Flush glass and shallow stone joints keep the rolling lane readable.", 196),
    2: ("Lower floor border", "Aqua enamel with copper clasps", "Scarf-jointed bronze sill",
        "Beveled", "A metal lip protects the glass at the edge of the court.", 76),
    3: ("Vertical walls", "Dressed-stone arches", "Banded kiln brick",
        "Beveled", "Cut stone joints and cast kiln bands give the wall a readable profile.", 151),
    4: ("Wall ledge and transition cap", "Rolled copper nosing", "Chamfered opalstone",
        "Beveled", "The projecting lip casts one clean edge shadow below the terrace.", 67),
    5: ("Upper playable surface", "Frosted lozenge glass", "Opal flags with bow-tie keys",
        "Subtle", "The terrace stays smooth across pane joints and inset keys.", 190),
    6: ("Upper floor border", "Seafoam fanlights", "Amber and amethyst lozenges",
        "Beveled", "A low brass rim protects the glass set into the horizontal edge.", 68),
    7: ("Ramp deck", "Violet glass with brass runners", "Aquamarine chevron courses",
        "Subtle", "Flush panels carry the pattern along the bank without a heavy tread.", 154),
    8: ("Ramp railguard", "Copper-rimmed portholes", "Blue conduit with saddle clamps",
        "Hybrid", "The copper hoops and collars stand proud of the smooth glass.", 83),
    9: ("Exterior facades", "Leaded glasshouse lancets", "Annealing furnace doors",
        "Hybrid", "Deep frames carry the roof around the flat glass panels.", SAMPLE // 2),
    10: ("Cooling channel", "Water over stepped weirs", "Caustics in a still pool",
         "Subtle", "Thin sheets break over the weir and collect in shallow ripples.", 133),
    11: ("Optical lenses", "Crown-glass bull’s-eye", "Octagonal Fresnel plate",
         "Hybrid", "A rigid mount holds the curved glass or its stepped optical facets.", round(SAMPLE * 0.3)),
    12: ("Translucent structures", "Crossing drawn-glass ribbons", "Jacketed molten-glass conduit",
         "Subtle", "Long sheets and blown jackets bend between their supports.", 117),
    13: ("Molten glass", "Furnace draw with hot threads", "Spiraling crucible gather",
         "None", "The liquid reads through flowing color and its own incandescence.", 168),
}


@lru_cache(maxsize=None)
def font(name, size):
    return ImageFont.truetype(name, size)


def sample(number, letter, height):
    with Image.open(ROOT / "swatches" / f"{number}{letter}.png") as file:
        source = file.convert("RGB")
    # Show complete architectural bays and mounted optics. Other samples repeat
    # at their original proportions so line width can be compared on both sides.
    if number == 9:
        return source.resize((SAMPLE, height), Image.Resampling.LANCZOS)
    repeat_width = SAMPLE // 2 if number == 11 else round(source.width * height / source.height)
    tile = source.resize((repeat_width, height), Image.Resampling.LANCZOS)
    strip = Image.new("RGB", (SAMPLE, height))
    start = 0 if number == 11 else (SAMPLE - repeat_width) // 2 % repeat_width - repeat_width
    for x in range(start, SAMPLE, repeat_width):
        strip.paste(tile, (x, 0))
    return strip


def draw_header(draw, section):
    draw.rectangle((0, 0, WIDTH, HEADER - 1), fill="#263346")
    draw.rectangle((0, HEADER - 3, WIDTH, HEADER - 1), fill="#c58755")
    draw.text((MARGIN, 15), "ORIGINAL ERA   /   MATERIAL VOTE", font=font("segoeuib.ttf", 15), fill="#dbba8e")
    draw.text((MARGIN - 2, 38), "Prism Foundry", font=font("georgiab.ttf", 51), fill="#fff3db")
    right = WIDTH - MARGIN
    draw.text((right, 53), section, anchor="rm", font=font("georgia.ttf", 30), fill="#fff3db")
    palette = ("#60738f", "#33aab2", "#99daca", "#dfb076", "#d77942", "#997ccd", "#ffcb68")
    for i, pigment in enumerate(palette):
        x = right - 7 * 33 + i * 33
        draw.rectangle((x, 84, x + 28, 91), fill=pigment)


def board(section, filename, numbers):
    row_space = 122
    top = HEADER + 19
    height = top + sum(row_space + ROWS[i][-1] for i in numbers) + 32
    sheet = Image.new("RGB", (WIDTH, height), PAPER)
    draw = ImageDraw.Draw(sheet)
    draw_header(draw, section)
    y = top
    for number in numbers:
        title, a, b, treatment, reason, art_height = ROWS[number]
        draw.text((MARGIN, y), str(number), font=font("georgiab.ttf", 27), fill=COPPER)
        draw.text((MARGIN + 51, y), title, font=font("segoeuib.ttf", 26), fill=INK)
        draw.text((WIDTH - MARGIN, y + 20), f"{number}C    N/A", anchor="rm",
                  font=font("segoeuib.ttf", 17), fill=MUTED)
        for x, letter, label in ((MARGIN, "A", a), (MARGIN + SAMPLE + GUTTER, "B", b)):
            draw.text((x, y + 40), f"{number}{letter}", font=font("segoeuib.ttf", 19), fill=COPPER)
            draw.text((x + 51, y + 40), label, font=font("segoeui.ttf", 20), fill=INK)
            sheet.paste(sample(number, letter, art_height), (x, y + 71))
            draw.rectangle((x, y + 71, x + SAMPLE - 1, y + 70 + art_height), outline="#828b91")
        notes_y = y + 77 + art_height
        draw.text((MARGIN, notes_y), treatment, font=font("segoeuib.ttf", 17), fill=COPPER)
        tag_width = draw.textlength(treatment, font=font("segoeuib.ttf", 17))
        draw.text((MARGIN + tag_width + 19, notes_y), reason, font=font("segoeui.ttf", 17), fill=MUTED)
        y += row_space + art_height
        draw.line((MARGIN, y - 10, WIDTH - MARGIN, y - 10), fill=RULE)
    draw.text((MARGIN, y), "C = current material. Prism Foundry has no existing set.",
              font=font("segoeui.ttf", 16), fill=MUTED)
    draw.text((WIDTH - MARGIN, y), "Albedo studies", font=font("segoeuii.ttf", 16), fill=MUTED, anchor="rt")
    sheet.save(ROOT / filename, optimize=True)


if __name__ == "__main__":
    for section in SECTIONS:
        board(*section)
