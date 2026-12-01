"""Compare matching in-game views from three Crisis City lighting passes."""
import json
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont


ROOT = Path(__file__).resolve().parents[2] / "test-results" / "crisis-city"
REVIEW = ROOT / "review"
HISTORICAL = [
    ("Previous", ROOT / "lighting-references" / "previous"),
    ("Red pass", ROOT / "lighting-references" / "red"),
    ("Corrected", REVIEW),
]
EXPERIMENT = [
    ("60/40 original", ROOT / "lighting-references" / "balance-original"),
    ("60/40 darker", REVIEW),
    ("50/50 darker", ROOT / "lighting-references" / "midpoint-darker"),
]
VIEWS = [
    ("01-lower", "Lower course"),
    ("02-middle", "Middle course"),
    ("03-upper", "Upper course"),
    ("04-material", "Material close-up"),
    ("05-city", "Ruined skyline"),
    ("06-ordinary", "First Try Smooth Decor"),
]
BG = "#1c2026"
FG = "#f4eee6"
ACCENT = "#ffb27b"
FONT = Path("C:/Windows/Fonts/segoeui.ttf")
BOLD = Path("C:/Windows/Fonts/segoeuib.ttf")


def label(canvas, position, value, size, bold=False, accent=False):
    font = ImageFont.truetype(str(BOLD if bold else FONT), size)
    ImageDraw.Draw(canvas).text(position, value, font=font, fill=ACCENT if accent else FG)


def compare(passes, output, overview_file, featured):
    output.mkdir(parents=True, exist_ok=True)
    records = []
    for _, folder in passes:
        frames = json.loads((folder / "manifest.json").read_text(encoding="utf-8"))
        records.append({frame["image"]: frame for frame in frames})

    overview = Image.new("RGB", (1548, 1185), BG)
    for col, (title, _) in enumerate(passes):
        label(overview, (10 + col * 514, 7), title, 30, True, col == featured)

    for row, (stem, name) in enumerate(VIEWS):
        file = stem + ".png"
        match = records[-1][file]
        images = []
        for (_, folder), manifest in zip(passes, records):
            frame = manifest[file]
            if frame["retro_mode"] != "production" or frame["fallback_builds"] != 0:
                raise ValueError(f"{folder.name}/{file} did not use the production render.")
            for key in ["act", "act_bake_sha256", "theme_bake_sha256", "camera_target", "camera", "zoom", "seed"]:
                if frame[key] != match[key]:
                    raise ValueError(f"{file} differs across captures for {key}.")
            with Image.open(folder / file) as photo:
                images.append(photo.convert("RGB"))
        w, h = images[0].size
        if any(image.size != (w, h) for image in images):
            raise ValueError(f"{file} differs in resolution.")
        full = Image.new("RGB", (3 * w + 24, h + 90), BG)
        for col, ((title, _), image) in enumerate(zip(passes, images)):
            x = col * (w + 8) + 4
            label(full, (x + 12, 3), title, 34, True, col == featured)
            label(full, (x + 12, 50), name, 23)
            full.paste(image, (x, 84))
            if row < 3:
                top = 60 + row * 374
                if col == 0:
                    label(overview, (10, top - 4), name, 22)
                thumb = image.resize((508, 339), Image.Resampling.LANCZOS)
                overview.paste(thumb, (6 + col * 514, top + 28))
        full.save(output / file)
    overview.save(overview_file, quality=94, subsampling=0)


if __name__ == "__main__":
    compare(HISTORICAL, REVIEW / "comparison", REVIEW / "08-lighting-comparison.jpg", 2)
    compare(EXPERIMENT, REVIEW / "lighting-study", REVIEW / "09-lighting-study.jpg", 1)
