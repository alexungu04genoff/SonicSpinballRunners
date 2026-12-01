"""Arrange the Godot albedos for the Space Colony ARK material vote."""
from math import ceil
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont


HERE = Path(__file__).resolve().parent
PAPER, INK, SECONDARY = "#f5f2ed", "#212436", "#51566a"
RULE, PANEL, HEADER = "#c9c8cb", "#e8e6e3", "#252638"
WIDTH, MARGIN, GAP, SWATCH = 1152, 38, 24, 428
COLUMN = (MARGIN, MARGIN + SWATCH + GAP, MARGIN + (SWATCH + GAP) * 2)
C_WIDTH = WIDTH - MARGIN - COLUMN[2]

# Response is a suggestion for later material work. C is the current ARK material.
ROWS = {
    1: ("Bottom floor", "Milled lilac circuit plates", "Midnight raceway plates",
        "Subtle", "Shallow panel seams keep the broad running surface readable."),
    2: ("Bottom floor border", "Rose curb with red chevrons", "Recessed cyan guide strip",
        "Beveled", "The curb rises at its lip, with the markings set into the face."),
    3: ("Walls", "Violet iris bulkhead", "Diagonal gantry ribs",
        "Beveled", "The hatch rim and load-bearing ribs stand proud of the hull skin."),
    4: ("Wall ledges and transition caps", "Violet coping over teal sill", "Steel seam with pale clamps",
        "Beveled", "A folded cap covers the exposed joint between deck and wall."),
    5: ("Second-floor surfaces", "Octagonal service hatch", "Pale removable access covers",
        "Subtle", "Access covers sit flush with the upper deck and open along narrow seams."),
    6: ("Second-floor borders", "Amber lamps over teal lip", "Stepped ivory edge stripe",
        "Subtle", "Small lenses and surface paint leave the upper lip nearly smooth."),
    7: ("Ramp decks", "Twin etched lanes with dark spine", "Transverse traction treads",
        "Subtle", "Grooves and shallow tread bars cross the ramp without breaking its slope."),
    8: ("Ramp railguards", "Yellow rail with violet crown", "Blue guard with inset lights",
        "Beveled", "The rounded rail and the bumper housing both have edges that catch light."),
    9: ("Exterior facades", "Amber cabin window banks", "White gantry around cyan glazing",
        "Hybrid", "Window frames and gantry ribs project around smooth glass."),
    10: ("Asteroid rock", "Cool fractured stone", "Bedded rock with impact pits",
         "Faceted", "Fractures, exposed beds and impact pits break the rock into planes."),
    11: ("Earth and starfield", "Blue Earth against open space", "Earth across the lower horizon",
         "None", "Earth, clouds and stars belong to a distant backdrop."),
}


def font(size, bold=False):
    return ImageFont.truetype("segoeuib.ttf" if bold else "segoeui.ttf", size)


def artwork(role, letter):
    with Image.open(HERE / "swatches" / f"{role}{letter}.png") as source:
        tile = source.convert("RGB")
    # Show complete modules and preserve their aspect ratios. Floors and rock repeat.
    repeats = 3 if role in (1, 5, 7, 10) else 1
    width = ceil(SWATCH / repeats)
    height = round(tile.height * width / tile.width)
    tile = tile.resize((width, height), Image.Resampling.LANCZOS)
    art = Image.new("RGB", (SWATCH, height))
    for x in range(0, SWATCH, width):
        art.paste(tile, (x, 0))
    return art


def sheet(section, roles, filename):
    samples = {role: [artwork(role, letter) for letter in "AB"] for role in roles}
    height = 124 + sum(119 + samples[role][0].height for role in roles) + 18
    board = Image.new("RGB", (WIDTH, height), PAPER)
    draw = ImageDraw.Draw(board)
    draw.rectangle((0, 0, WIDTH, 96), fill=HEADER)
    draw.text((MARGIN, 11), "Space Colony ARK", font=font(42, True), fill="#f7f5ef")
    draw.text((MARGIN+2, 65), "PHASE 1    /    TEXTURE CHOICES", font=font(14, True), fill="#bfc1d6")
    draw.text((WIDTH-MARGIN, 41), section, font=font(23), anchor="rm", fill="#f2c469")
    y = 116
    for role in roles:
        name, a, b, response, reason = ROWS[role]
        swatch_height = samples[role][0].height
        draw.text((MARGIN, y), f"{role:02d}", font=font(22, True), fill="#665c78")
        draw.text((MARGIN+48, y-2), name, font=font(24, True), fill=INK)
        draw.text((MARGIN, y+35), f"{response}   ·   {reason}", font=font(17), fill=SECONDARY)
        art_y = y+66
        for x, sample in zip(COLUMN, samples[role]):
            board.paste(sample, (x, art_y))
        x = COLUMN[2]
        draw.rectangle((x, art_y, x+C_WIDTH-1, art_y+swatch_height-1), fill=PANEL)
        cy = art_y + swatch_height/2
        draw.text((x+14, cy-9), "N/A", font=font(19, True), fill=SECONDARY, anchor="lm")
        draw.text((x+14, cy+14), "No ARK material", font=font(15), fill=SECONDARY, anchor="lm")
        for x, letter, label in zip(COLUMN, "ABC", (a, b, "Current")):
            label_y = art_y+swatch_height+6
            draw.text((x, label_y), f"{role}{letter}", font=font(18, True), fill="#5e526f")
            draw.text((x+47, label_y), label, font=font(18), fill=INK)
        y += 119+swatch_height
        if role != roles[-1]:
            draw.line((MARGIN, y-10, WIDTH-MARGIN, y-10), fill=RULE)
    board.save(HERE / filename, optimize=True)


if __name__ == "__main__":
    sheet("Lower deck and hull", range(1, 5), "01-lower-deck.png")
    sheet("Upper deck and ramps", range(5, 9), "02-upper-deck.png")
    sheet("Station exterior and orbit", range(9, 12), "03-exterior.png")
