"""Publish the three matched camera sheets from verified Prototype captures."""
import json
import shutil
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[2]
RAW = ROOT / "test-results/crazy-gadget/atmospheres"
OUT = ROOT / "docs/crazy-gadget-review/atmospheres"
LOOKS = {
    "default": "Default",
    "chemical_plant": "Chemical Plant",
    "wacky_workbench_good_future": "Wacky Workbench · Good Future",
    "techno_base": "Techno Base",
    "mad_matrix": "Mad Matrix",
    "overclocked": "Overclocked",
}
VIEWS = [
    ("A", "Serve court", "serve", "01-classic-court.png"),
    ("B", "Traversal court", "traversal", "03-traversal-court.png"),
    ("C", "Orbital environment", "orbital", "05-orbital-range.png"),
]


def verify():
    baseline = json.loads((RAW / "default/receipt.json").read_text(encoding="utf-8"))
    for look in LOOKS:
        record = json.loads((RAW / look / "receipt.json").read_text(encoding="utf-8"))
        assert record["verified"] and record["atmosphere"]["id"] == look
        assert record["disk_acts"] == record["disk_themes"] == 1 and record["fallback_builds"] == 0
        assert record["retro_mode"] == "production" and "--graphics-profile=low" in record["renderer"]["user_arguments"]
        for key in ("seed", "frames", "act_bake_sha256", "theme_bake_sha256", "retro_effects"):
            assert record[key] == baseline[key], (look, key)
        if look != "default":
            assert record["active_weather"] and len(list((RAW / look / "motion").glob("*.jpg"))) == 24


def build():
    verify()
    OUT.mkdir(parents=True, exist_ok=True)
    title = ImageFont.truetype("C:/Windows/Fonts/segoeuib.ttf", 37)
    label = ImageFont.truetype("C:/Windows/Fonts/segoeui.ttf", 25)
    index_font = ImageFont.truetype("C:/Windows/Fonts/consolab.ttf", 28)
    for letter, name, slug, filename in VIEWS:
        w, h = 648, 450
        canvas = Image.new("RGB", (3 * w + 4 * 24, 2 * h + 207), "#172124")
        pen = ImageDraw.Draw(canvas)
        pen.text((24, 20), letter, font=index_font, fill="#94d5ba")
        pen.text((72, 10), name, font=title, fill="#f3f6f2")
        for i, (look, display) in enumerate(LOOKS.items()):
            full = OUT / look
            full.mkdir(exist_ok=True)
            source = RAW / look / filename
            shutil.copyfile(source, full / (slug + ".png"))
            x, y = 24 + i % 3 * (w + 24), 74 + i // 3 * (h + 60)
            with Image.open(source) as image:
                assert image.size == (1440, 1000)
                canvas.paste(image.convert("RGB").resize((w, h), Image.Resampling.LANCZOS), (x, y))
            pen.text((x, y + h + 5), display, font=label, fill="#e1e9e7")
        canvas.save(OUT / (letter + "-" + slug + ".png"))
    for look in LOOKS:
        if look == "default":
            continue
        receipt = json.loads((RAW / look / "receipt.json").read_text(encoding="utf-8"))
        period = receipt["atmosphere"]["values"].get("weather/color_pulse/cycle_seconds", 8)
        frames = []
        for sample in sorted((RAW / look / "motion").glob("*.jpg")):
            with Image.open(sample) as image:
                frames.append(image.convert("RGB"))
        frames[0].save(OUT / look / "motion.webp", save_all=True, append_images=frames[1:],
                       duration=round(1000 * period / len(frames)), loop=0, quality=86, method=4)


if __name__ == "__main__":
    build()
