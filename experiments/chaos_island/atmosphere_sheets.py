"""Assemble matched Chaos Island stills and the six-way weather reel."""
from io import BytesIO
from pathlib import Path
import json
import subprocess

from PIL import Image, ImageDraw, ImageFont

OUT = Path(__file__).resolve().parents[2] / "test-results/chaos-island/atmospheres"
IDS = ("default", "red_mountain", "lava_reef_2", "flame_core", "sulfur_veil", "obsidian_eclipse")
VIEWS = {"gameplay": "Gameplay", "ground": "Lower playable ground", "background": "Caldera and mineral terraces"}
FONT = Path("C:/Windows/Fonts/segoeui.ttf")
BOLD = FONT.with_name("segoeuib.ttf")


def sheet(images, names, title, size):
    width, height = size
    gap, top, caption = 12, 64, 40
    canvas = Image.new("RGB", (width * 3 + gap * 4, (height + caption) * 2 + top + gap * 2), "#181d25")
    draw = ImageDraw.Draw(canvas)
    heading = ImageFont.truetype(str(BOLD), 27)
    label = ImageFont.truetype(str(FONT), 21)
    draw.text((gap, 13), f"Chaos Island   /   {title}", font=heading, fill="#f3f0e7")
    for i, (frame, name) in enumerate(zip(images, names)):
        x = gap + (i % 3) * (width + gap)
        y = top + (i // 3) * (height + caption + gap)
        canvas.paste(frame.convert("RGB").resize(size, Image.Resampling.LANCZOS), (x, y))
        draw.text((x, y + height + 4), name, font=label, fill="#e1dfd7")
    return canvas


def read_movie(path):
    data = path.read_bytes()
    start = 0
    frames = []
    while start < len(data):
        if data[start:start + 2] != b"\xff\xd8":
            raise ValueError(f"Invalid frame boundary in {path}")
        end = data.index(b"\xff\xd9", start + 2) + 2
        with Image.open(BytesIO(data[start:end])) as image:
            frames.append(image.convert("RGB"))
        start = end
    if len(frames) != 48:
        raise ValueError(f"Incomplete six-second recording in {path}")
    return frames


def ground_study(records):
    subjects = ("default", "red_mountain", "obsidian_eclipse")
    frames, labels = [], []
    for folder, phase in [(OUT / "ground-before", "Before"), (OUT, "After")]:
        for key in subjects:
            receipt = json.loads((folder / key / "receipt.json").read_text(encoding="utf-8"))
            current = records[IDS.index(key)]
            assert receipt["atmosphere"] == current["atmosphere"]
            assert receipt["views"]["ground"] == current["views"]["ground"]
            with Image.open(folder / key / "ground.png") as img:
                # Same viewport crop preserves several complete fractures and the bumper for scale.
                frames.append(img.crop((128, 202, 1280, 1000)))
            labels.append(f"{current['atmosphere']['name']}  ·  {phase}")
    sheet(frames, labels, "Lower ground before and after", (576, 400)).save(
        OUT / "ground-before-after.jpg", quality=95)

    size = 248
    columns = ["Albedo", "Normal", "Height", "Relief on", "Relief off"]
    canvas = Image.new("RGB", (1320, 680), "#181d25")
    draw = ImageDraw.Draw(canvas)
    title = ImageFont.truetype(str(BOLD), 26)
    label = ImageFont.truetype(str(FONT), 18)
    draw.text((14, 8), "Default lower ground   /   Material channels and clean render", font=title, fill="#f3f0e7")
    for row, (map_dir, camera_dir, phase) in enumerate([
            (OUT / "ground-before/maps", OUT / "ground-before/default", "Before"),
            (OUT / "ground-after/maps", OUT / "default", "After")]):
        y = 52 + 314 * row
        draw.text((14, y), phase, font=title, fill="#e1dfd7")
        files = [map_dir / f"rope_basalt{suffix}.png" for suffix in ["", "_normal", "_height"]]
        files += [camera_dir / "ground-clean.png", camera_dir / "ground-clean-flat-normal.png"]
        for col, path in enumerate(files):
            with Image.open(path) as img:
                if col >= 3:
                    img = img.crop((585, 603, 825, 843))
                x = 14 + col * 260
                canvas.paste(img.convert("RGB").resize((size, size), Image.Resampling.LANCZOS), (x, y + 32))
                draw.text((x, y + 282), columns[col], font=label, fill="#dddcd5")
    canvas.save(OUT / "ground-diagnostics.jpg", quality=96)


def main():
    records = [json.loads((OUT / key / "receipt.json").read_text(encoding="utf-8")) for key in IDS]
    names = [r["atmosphere"]["name"] for r in records]
    if (OUT / "ground-before/default/receipt.json").exists() and (OUT / "ground-after/maps").is_dir():
        ground_study(records)
    for view, title in VIEWS.items():
        state = records[0]["views"][view]
        for record in records:
            assert record["views"][view] == state, f"Unmatched {view} camera or game state"
            assert record["retro_effects"] == [2, 4, 3] and record["fallback_builds"] == 0
        with_images = [Image.open(OUT / key / f"{view}.png") for key in IDS]
        sheet(with_images, names, title, (576, 400)).save(OUT / f"{view}-comparison.jpg", quality=94)
        for img in with_images:
            img.close()
    movies = [read_movie(OUT / key / "motion.mjpg") for key in IDS]
    process = subprocess.Popen(
        ["ffmpeg", "-hide_banner", "-loglevel", "error", "-y", "-f", "image2pipe", "-vcodec", "mjpeg",
         "-framerate", "8", "-i", "-", "-vf", "fps=24", "-c:v", "libx264", "-pix_fmt", "yuv420p",
         "-crf", "17", "-movflags", "+faststart", str(OUT / "weather-in-motion.mp4")],
        stdin=subprocess.PIPE, creationflags=getattr(subprocess, "CREATE_NO_WINDOW", 0))
    for frames in zip(*movies):
        sheet(frames, names, "Weather in motion", (432, 300)).save(process.stdin, format="JPEG", quality=94)
    process.stdin.close()
    if process.wait():
        raise RuntimeError("Weather reel encoding failed")


if __name__ == "__main__":
    main()
