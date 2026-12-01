"""Assemble the Chaos Island review sheets from Godot captures. Requires Pillow."""
from pathlib import Path
import json

from PIL import Image, ImageDraw, ImageFont


OUTPUT = Path(__file__).resolve().parents[2] / "test-results" / "chaos-island" / "review"
FONTS = Path("C:/Windows/Fonts")


def font(size, bold=False):
    return ImageFont.truetype(str(FONTS / ("segoeuib.ttf" if bold else "segoeui.ttf")), size)


def catalog():
    slots = json.loads((OUTPUT / "catalog" / "slots.json").read_text())
    sheet = Image.new("RGB", (1520, 1350), "#1b2029")
    draw = ImageDraw.Draw(sheet)
    draw.text((34, 16), "Chaos Island", font=font(34, True), fill="#f2eade")
    draw.text((285, 28), "Authored decor catalog", font=font(19), fill="#c0c5d0")
    for row, tier in enumerate(("small", "medium", "large", "landmark")):
        group = [slot for slot in slots if slot["tier"] == tier]
        y = 82 + row * 314
        title = "Big" if tier == "large" else tier.title()
        draw.text((34, y), f"{title}  /  {len(group)}", font=font(22, True), fill="#bfcbd1")
        draw.line((210, y + 18, 1488, y + 18), fill="#49505a")
        start = (sheet.width - (len(group) - 1) * 367 - 347) // 2
        for index, slot in enumerate(group):
            x = start + index * 367
            with Image.open(OUTPUT / "catalog" / (slot["id"] + ".png")) as source:
                image = source.resize((347, 266), Image.Resampling.LANCZOS)
                sheet.paste(image.crop((0, 24, 347, 242)), (x, y + 39))
            draw.text((x + 4, y + 259), slot["id"].replace("_", " ").title(), font=font(19, True), fill="#f5efdf")
            size = f"{slot['width']:.2f} × {slot['depth']:.2f} cells   ·   {slot['height']:.2f} high"
            draw.text((x + 4, y + 284), size, font=font(14), fill="#b0b8c2")
    sheet.save(OUTPUT / "decor-catalog.jpg", quality=93)


def courts():
    sheet = Image.new("RGB", (1416, 390), "#20242d")
    draw = ImageDraw.Draw(sheet)
    for index, name in enumerate(("lower", "middle", "upper")):
        x = 12 + index * 468
        with Image.open(OUTPUT / (name + ".png")) as source:
            sheet.paste(source.resize((456, 317), Image.Resampling.LANCZOS), (x, 10))
        draw.text((x + 4, 337), name.title() + " court", font=font(22, True), fill="#f2eade")
    sheet.save(OUTPUT / "gameplay-strip.jpg", quality=93)


if __name__ == "__main__":
    catalog()
    courts()
