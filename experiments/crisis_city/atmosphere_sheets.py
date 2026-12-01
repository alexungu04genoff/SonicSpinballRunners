"""Assemble the three matched Retro reviews and export weather motion from the game frames."""
from pathlib import Path
import json

from PIL import Image, ImageDraw, ImageFont


ROOT = Path(__file__).resolve().parents[2] / "test-results/crisis-city/atmosphere-expansion"
NAMES = [
    ("default", "Default"), ("westopolis", "Westopolis"), ("sunset_heights", "Sunset Heights"),
    ("after_the_sirens", "After the Sirens"), ("ashfall_morning", "Ashfall Morning"),
    ("null_space", "Null Space"), ("chaotic_inferno", "Chaotic Inferno"),
]
VIEWS = {"A": "Normal gameplay", "B": "Urban architecture", "C": "Ruined skyline"}
FONTS = Path("C:/Windows/Fonts")


def text(draw, at, words, size, bold=False, fill="#f3f0e9"):
    font = ImageFont.truetype(str(FONTS / ("segoeuib.ttf" if bold else "segoeui.ttf")), size)
    draw.text(at, words, font=font, fill=fill)


def main():
    manifests = {key: json.loads((ROOT / key / "manifest.json").read_text("utf-8")) for key, _ in NAMES}
    reference = manifests["default"]
    for key, _ in NAMES:
        entry = manifests[key]
        for field in ("act", "act_bake_sha256", "theme_bake_sha256", "views", "seed", "retro_effects"):
            if entry[field] != reference[field]:
                raise ValueError(f"{key} has a different {field}")
        if entry["retro_mode"] != "production" or entry["atmosphere"]["id"] != key or entry["fallback_builds"] != 0:
            raise ValueError(f"{key} did not use the requested saved production appearance")
        with Image.open(ROOT / key / "motion.png") as strip:
            frames = []
            for n in range(14):
                x, y = n % 7 * 480, n // 7 * 320
                frames.append(strip.crop((x, y, x + 480, y + 320)).convert("RGB"))
            times = entry["motion_milliseconds"]
            durations = [min(1500, max(100, b-a)) for a, b in zip(times, times[1:])]
            frames[0].save(ROOT / key / "weather.webp", save_all=True, append_images=frames[1:],
                           loop=0, duration=durations + [durations[-1]], quality=83, method=4)
    for view, title in VIEWS.items():
        w, h, gap, margin = 612, 408, 18, 30
        width = 2 * margin + w*4 + gap*3
        sheet = Image.new("RGB", (width, 1080), "#191d24")
        draw = ImageDraw.Draw(sheet)
        text(draw, (margin, 12), "Crisis City", 48, True)
        text(draw, (margin + 240, 24), title, 34, False, "#eeb58f")
        for i, (key, name) in enumerate(NAMES):
            row, col = (0, i) if i < 4 else (1, i - 4)
            x = margin + (0 if row == 0 else (w + gap)//2) + col*(w+gap)
            y = 93 + row*483
            text(draw, (x, y - 2), name, 25, True)
            with Image.open(ROOT / key / (view+".png")) as photo:
                sheet.paste(photo.convert("RGB").resize((w, h), Image.Resampling.LANCZOS), (x, y+39))
        sheet.save(ROOT / ("sheet-" + view.lower() + ".png"))


if __name__ == "__main__":
    main()
