"""Lay out the rendered Stardust Speedway swatches for the Phase 1 vote."""
from functools import lru_cache
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFont, ImageOps


HERE = Path(__file__).resolve().parent
SWATCHES = HERE / "swatches"
WIDTH, MARGIN, GAP, SAMPLE = 1184, 36, 20, 458
COLS = (MARGIN, MARGIN + SAMPLE + GAP, MARGIN + 2 * (SAMPLE + GAP))
C_WIDTH = WIDTH - MARGIN - COLS[2]
PAPER, INK, SECONDARY = "#f5f2eb", "#21263b", "#505569"
RULE, HEADER, GOLD = "#cfcac1", "#1a2035", "#f0c67b"

ROWS = {
    1: ("Bottom floor", "Indigo plates with brass keys", "Fan-stamped green enamel",
        "Subtle", "Flush joints and shallow stamping leave the rolling surface smooth."),
    2: ("Bottom floor border", "Slotted brass curb", "Inset amber light boxes",
        "Beveled", "The curb lip stands above the cut slots and the inset glass."),
    3: ("Walls", "Brass return pipes", "Violet lattice truss",
        "Hybrid", "Pipe saddles and girder plates project from the dark backing."),
    4: ("Wall ledges and transition caps", "Saddle-clamped brass coping", "Overlapping violet sill plates",
        "Beveled", "Folded metal covers the joint where the wall meets the upper floor."),
    5: ("Second-floor surfaces", "Fluted pewter plates", "Violet service hatch",
        "Subtle", "Shallow flutes and flush hatches preserve the broad, smooth upper deck."),
    6: ("Second-floor borders", "Ivory keys under a brass lip", "Twin mint lines in violet trim",
        "Subtle", "The inlays sit close to the face of the narrow upper lip."),
    7: ("Ramp decks", "Brass guide channels", "Green cross-tread plates",
        "Subtle", "The guides run along the slope and the shallow treads run across it."),
    8: ("Ramp railguards", "Brass tube with silver sleeves", "Twin green pipes with violet clamps",
        "Beveled", "The sleeves and clamps stand proud of the smooth rail tubes."),
    9: ("Exterior facades", "Brass fanlight windows", "Stacked lilac ribbon windows",
        "Hybrid", "Raised frames surround the smooth window glass."),
    10: ("Lamp posts", "Three fluted opal cups", "Twin ribbed amber lanterns",
         "Hybrid", "Each lit lens has shallow fluting and a raised metal rim or guard."),
    11: ("Musical machinery", "Stepped organ pipes", "Valved brass horn on green enamel",
         "Faceted", "The pipes and flared bell have broad metal faces around recessed mouths."),
    12: ("Distant skyline", "Stars above an indigo viaduct", "Crimson clouds and tiered towers",
         "None", "The painted skyline sits beyond the track and needs no surface relief."),
}


@lru_cache(maxsize=None)
def font(size, bold=False):
    return ImageFont.truetype("segoeuib.ttf" if bold else "segoeui.ttf", size)


def load_rgb(name):
    with Image.open(SWATCHES / name) as image:
        return image.convert("RGB")


def inset(panel, image, box):
    left, top, width, height = box
    scaled = ImageOps.contain(image, (width, height), Image.Resampling.LANCZOS)
    panel.paste(scaled, (left + (width - scaled.width) // 2, top + (height - scaled.height) // 2))


def post_preview(letter, glass):
    post = load_rgb(f"10{letter}-post.png")
    background = post.getpixel((0, 0))
    panel = Image.new("RGB", (SAMPLE, 224), background)
    mask = ImageChops.difference(post, Image.new("RGB", post.size, background))
    left, top, right, bottom = mask.convert("L").point(lambda p: 255 if p > 17 else 0).getbbox()
    full = post.crop((left - 8, top - 8, right + 8, bottom + 8))
    head = post.crop((left - 9, top - 7, right + 9, top + int((bottom - top) * 0.39)))
    inset(panel, full, (7, 5, 151, 212))
    inset(panel, head, (170, 6, 277, 136))
    ImageDraw.Draw(panel).text((175, 149), "GLASS WRAP", font=font(11, True), fill="#cfccda")
    inset(panel, glass, (174, 170, 266, 44))
    return panel


def sample(role, letter):
    tile = load_rgb(f"{role}{letter}.png")
    if role == 10:
        return post_preview(letter, tile)
    repeats = 3 if role in (1, 5, 7) else 1
    art = Image.new("RGB", (tile.width * repeats, tile.height))
    for i in range(repeats):
        art.paste(tile, (tile.width * i, 0))
    return art.resize((SAMPLE, round(art.height * SAMPLE / art.width)), Image.Resampling.LANCZOS)


def sheet(section, roles, filename):
    samples = {role: [sample(role, letter) for letter in "AB"] for role in roles}
    height = 118 + sum(126 + samples[role][0].height for role in roles) + 10
    board = Image.new("RGB", (WIDTH, height), PAPER)
    d = ImageDraw.Draw(board)
    d.rectangle((0, 0, WIDTH, 99), fill=HEADER)
    d.rectangle((0, 98, WIDTH, 101), fill=GOLD)
    d.text((MARGIN, 8), "Stardust Speedway", font=font(41, True), fill="#fcf5e6")
    d.text((MARGIN + 2, 66), "PHASE 1   /   TEXTURE CHOICES", font=font(14, True), fill="#b9c9de")
    d.text((WIDTH - MARGIN, 47), section, font=font(24), fill=GOLD, anchor="rm")
    y = 116
    for role in roles:
        name, a, b, treatment, reason = ROWS[role]
        d.text((MARGIN, y), f"{role:02d}", font=font(21, True), fill="#775938")
        d.text((MARGIN + 45, y - 3), name, font=font(25, True), fill=INK)
        d.text((WIDTH - MARGIN, y + 15), f"Future treatment  ·  {treatment}", font=font(16),
               fill=SECONDARY, anchor="rm")
        d.text((MARGIN + 45, y + 32), reason, font=font(17), fill=SECONDARY)
        labels_y = y + 65
        for x, letter, label, color in zip(COLS, "ABC", (a, b, "Current"),
                                          ("#835523", "#604a83", SECONDARY)):
            d.text((x, labels_y), f"{role}{letter}", font=font(18, True), fill=color)
            d.text((x + 47, labels_y), label, font=font(18), fill=INK)
        art_y = y + 95
        art_height = samples[role][0].height
        for x, art in zip(COLS, samples[role]):
            board.paste(art, (x, art_y))
        x = COLS[2]
        d.rectangle((x, art_y, x + C_WIDTH - 1, art_y + art_height - 1), fill="#e7e4dc")
        middle = art_y + art_height // 2
        d.text((x + 14, middle - 10), "N/A", font=font(20, True), fill=SECONDARY, anchor="lm")
        d.text((x + 14, middle + 14), "No Zone material", font=font(14), fill=SECONDARY, anchor="lm")
        y += art_height + 126
        if role != roles[-1]:
            d.line((MARGIN, y - 14, WIDTH - MARGIN, y - 14), fill=RULE)
    board.save(HERE / filename, optimize=True)


if __name__ == "__main__":
    sheet("Ground and structure", range(1, 5), "01-ground-and-structure.png")
    sheet("Upper track and ramps", range(5, 9), "02-upper-track-and-ramps.png")
    sheet("City, lamps and skyline", range(9, 13), "03-city-lamps-and-skyline.png")
