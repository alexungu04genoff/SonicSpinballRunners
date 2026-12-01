"""Original repeating roof panels and the distant city under Stardust's viaducts."""
from pathlib import Path
from random import Random

from PIL import Image, ImageDraw


ART = Path(__file__).resolve().parents[2] / "assets/textures/stardust_speedway"


def roof_tile():
    image = Image.new("RGB", (256, 256), "#393052")
    d = ImageDraw.Draw(image)
    for x, y, w, h in [(3, 3, 149, 100), (160, 3, 91, 100), (3, 111, 92, 139), (103, 111, 148, 139)]:
        d.rounded_rectangle((x, y, x+w, y+h), radius=5, fill="#493b62", outline="#231f39", width=3)
        d.line((x+7, y+5, x+w-7, y+5), fill="#685576", width=2)
    d.rounded_rectangle((22, 23, 135, 80), radius=7, fill="#28223c", outline="#645572", width=3)
    for y in range(32, 75, 12):
        d.rectangle((32, y, 124, y+4), fill="#827189")
    for x in (179, 192, 205, 218):
        d.rectangle((x, 21, x+5, 65), fill="#352a48")
    d.line([(19, 138), (68, 138), (77, 146), (77, 215)], fill="#79617a", width=5)
    d.rounded_rectangle((124, 147, 226, 216), radius=9, fill="#403650", outline="#352a47", width=3)
    for x in (138, 202):
        d.rectangle((x, 159, x+12, 164), fill="#71627b")
    return image


def building(draw, rng, x, y, w, h):
    drop = rng.randrange(8, 15)
    roof = rng.choice(["#453459", "#352a50", "#44304f", "#383052", "#302e4b"])
    line = rng.choice(["#886293", "#71638d", "#645582"])
    light = rng.choice(["#b18ba7", "#ad81aa", "#af8c6b", "#7d9b9e"])
    draw.rectangle((x+3, y+drop, x+w+3, y+h+drop), fill="#171629")
    draw.rectangle((x, y, x+w, y+h+drop), fill="#282039", outline="#151629", width=2)
    draw.rectangle((x, y, x+w, y+h), fill=roof, outline="#534360", width=2)
    draw.line((x+3, y+h, x+w-3, y+h), fill=line, width=2)
    for wx in range(x+6, x+w-5, 9):
        if rng.random() > 0.21:
            draw.rectangle((wx, y+h+4, wx+4, y+h+6), fill=light)
    if w >= 49 and h >= 29:
        for ry in range(y+8, min(y+h-4, y+28), 6):
            draw.rectangle((x+7, ry, x+w//2, ry+2), fill=line)
        if rng.random() < 0.55:
            draw.ellipse((x+w-20, y+6, x+w-8, y+18), fill="#29263d", outline=line, width=2)


def lower_city():
    rng = Random(107)
    image = Image.new("RGB", (768, 768), "#17192d")
    d = ImageDraw.Draw(image)
    # Broad boulevards separate groups of adjoining roofs. Streets wrap at the tile edges.
    for y in range(0, 768, 128):
        d.rectangle((0, y, 768, y+11), fill="#252944")
        for x in range(4, 768, 27):
            d.line((x, y+5, x+9, y+5), fill="#776483", width=2)
    for row in range(6):
        x = [0, 46, 90][row%3]
        for width in (112, 149, 123, 108, 157, 119):
            block = Image.new("RGBA", (width, 114))
            pen = ImageDraw.Draw(block)
            split = rng.randrange(49, width-32)
            building(pen, rng, 3, 5, split-7, rng.randrange(30, 43))
            building(pen, rng, 5, 65, split-11, rng.randrange(25, 34))
            building(pen, rng, split+4, 17, width-split-12, rng.randrange(55, 74))
            for left in (x, x-768):
                image.paste(block, (left, row*128+14), block)
            x += width
    return image


if __name__ == "__main__":
    roof_tile().save(ART / "district-roofs.png")
    lower_city().save(ART / "lower-city.png")
