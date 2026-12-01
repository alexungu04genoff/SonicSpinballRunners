"""Typeset the rendered slot models and their measured sizes."""
from pathlib import Path
import json

from PIL import Image, ImageDraw, ImageFont

root = Path(__file__).resolve().parents[2] / "test-results/crisis-city"
catalog = root / "catalog"
models = json.loads((catalog / "models.json").read_text(encoding="utf-8"))
width, height = 1840, 1535
sheet = Image.new("RGB", (width, height), "#1b2028")
draw = ImageDraw.Draw(sheet)


def font(size, bold=False):
    return ImageFont.truetype("C:/Windows/Fonts/" + ("segoeuib.ttf" if bold else "segoeui.ttf"), size)


def text(x, y, string, size, color, bold=False):
    draw.text((x, y), string, font=font(size, bold), fill=color)


text(52, 23, "CRISIS CITY", 51, "#f2eee4", True)
text(54, 91, "Authored decor catalog", 25, "#c8d0d5")
text(1386, 48, "SONIC SPINBALL RUNNERS", 21, "#e5ad76", True)
for row, (slot, label) in enumerate([("small", "Small"), ("medium", "Medium"), ("large", "Big"), ("landmark", "Landmark")]):
    y = 154 + row * 339
    members = [m for m in models if m["slot"] == slot]
    draw.line((54, y, width-54, y), fill="#55616a", width=1)
    text(54, y+14, label, 26, "#efb37a", True)
    for index, m in enumerate(members):
        x = 56 + index * 435
        photo = Image.open(catalog / (m["id"] + ".png")).convert("RGB")
        sheet.paste(photo.resize((415, 230), Image.Resampling.LANCZOS), (x, y+54))
        title = m["id"].replace("_", " ").capitalize().replace(" h column", " H-column")
        text(x, y+285, title, 23, "#ecece8", True)
        size = f'{m["width"]:.2f} × {m["depth"]:.2f} × {m["height"]:.2f} cells'
        text(x, y+315, size, 15, "#a9b5c1")
text(54, 1508, "Actual slot models, individually framed. Dimensions give width × depth × height at authored scale 1.", 16, "#bdc5cc")
(root / "review").mkdir(exist_ok=True)
sheet.save(root / "review/07-decor-catalog.png", optimize=True)
