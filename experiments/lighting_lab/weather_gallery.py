"""Build the local gallery from weather_review.gd screenshots and timings."""
import base64
import bisect
import json
import re
import statistics
import subprocess
import sys
import tempfile
import wave
import zipfile
from html import escape
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "test-results/atmosphere-weather"
ZONES = {"green_hill": "Green Hill", "ice_cap": "Ice Cap", "egg_fleet": "Egg Fleet"}
effects_source = (ROOT / "scripts/atmosphere/weather.gd").read_text(encoding="utf-8")
EFFECTS = {key: title for title, key in re.findall(r'\["([^"]+)", "weather/(\w+)", "number"', effects_source)}


def font(size):
    try:
        return ImageFont.truetype("arial.ttf", size)
    except OSError:
        return ImageFont.load_default(size=size)


def encode_movies():
    directory = OUT / "videos"
    directory.mkdir(exist_ok=True)
    with tempfile.TemporaryDirectory() as tmp:
        for key, title in EFFECTS.items():
            header = Image.new("RGB", (1440, 46), "#101923")
            draw = ImageDraw.Draw(header)
            for i, zone in enumerate(ZONES.values()):
                draw.text((i * 480 + 12, 8), zone, font=font(23), fill="white")
            poster = Image.new("RGB", (1440, 384))
            poster.paste(header)
            for i, zone in enumerate(ZONES):
                with Image.open(OUT / zone / (key + ".png")) as still:
                    poster.paste(still.resize((480, 338), Image.Resampling.LANCZOS), (i * 480, 46))
            poster.save(directory / (key + ".jpg"), quality=88)
            label = Path(tmp) / "header.png"
            header.save(label)
            command = ["ffmpeg", "-hide_banner", "-loglevel", "error", "-y"]
            for zone in ZONES:
                command += ["-f", "mjpeg", "-framerate", "24", "-i", str(OUT / zone / "motion" / (key + ".mjpg"))]
            command += ["-i", str(label)]
            if key == "thunder":
                command += ["-i", str(OUT / "thunder.wav")]
            command += ["-filter_complex", "[0:v][1:v][2:v]hstack=inputs=3:shortest=1[world];"
                        "[3:v][world]vstack=inputs=2[v]", "-map", "[v]"]
            if key == "thunder":
                command += ["-map", "4:a", "-af", "adelay=1680,volume=0.36,apad", "-c:a", "aac", "-b:a", "64k"]
            seconds = 8 if key == "heat" else 4
            command += ["-t", str(seconds), "-r", "24", "-c:v", "libx264", "-preset", "fast", "-crf", "20",
                        "-pix_fmt", "yuv420p", "-movflags", "+faststart", "-metadata", f"title={title}",
                        str(directory / (key + ".mp4"))]
            subprocess.run(command, check=True)
            print(f"Encoded {title}", flush=True)
    with zipfile.ZipFile(OUT / "weather-clips.zip", "w", compression=zipfile.ZIP_STORED) as archive:
        for key in EFFECTS:
            archive.write(directory / (key + ".mp4"), key + ".mp4")


def leaf_opacity_sheet():
    base = OUT / "green_hill"
    if not (base / "leaves-clear-screen.png").exists():
        return
    board = Image.new("RGB", (1008, 581), "#101923")
    draw = ImageDraw.Draw(board)
    for i, (suffix, label) in enumerate([("solid", "Solid leaves"), ("soft-edge", "Edge opacity 10%"),
                                         ("soft-center", "Leaf center opacity 15%")]):
        x = i * 336 + 4
        draw.text((x, 4), label, font=font(19), fill="white")
        with Image.open(base / f"leaves-{suffix}.png") as im:
            crop = im.crop((326, 267, 590, 403))
            board.paste(crop.resize((328, 169), Image.Resampling.LANCZOS), (x, 34))
    for i, (suffix, label) in enumerate([("solid", "Screen center opacity 100%"),
                                         ("clear-screen", "Screen center opacity 0%")]):
        x = i * 504 + 4
        draw.text((x, 208), label, font=font(19), fill="white")
        with Image.open(base / f"leaves-{suffix}.png") as im:
            board.paste(im.resize((496, 348), Image.Resampling.LANCZOS), (x, 233))
    board.save(OUT / "leaf-opacity.jpg", quality=94)


def sheet(zone):
    board = Image.new("RGB", (1120, 1090), "#101923")
    draw = ImageDraw.Draw(board)
    draw.text((12, 8), ZONES[zone], font=font(30), fill="white")
    for i, (key, title) in enumerate([("off", "Weather off"), *EFFECTS.items()]):
        x, y = 8 + i % 4 * 278, 55 + i // 4 * 207
        draw.text((x, y), title, fill="#e6f2ef", font=font(18))
        with Image.open(OUT / zone / (key + ".png")) as pic:
            pic.thumbnail((267, 176), Image.Resampling.LANCZOS)
            board.paste(pic, (x, y + 25))
    board.save(OUT / f"{zone}-effects.jpg", quality=92)
    for key in ["off", *EFFECTS, "stack"]:
        with Image.open(OUT / zone / (key + ".png")) as pic:
            pic.thumbnail((512, 360), Image.Resampling.LANCZOS)
            pic.convert("RGB").save(OUT / zone / (key + "-thumb.jpg"), quality=87)


def process_costs(zone, records):
    # Optional Windows GetProcessTimes samples in (Unix seconds, CPU seconds).
    path = OUT / zone / "cpu-samples.json"
    if not path.exists():
        return
    samples = json.loads(path.read_text())
    stamps = [row[0] for row in samples]

    def interpolate(t):
        i = min(max(1, bisect.bisect(stamps, t)), len(samples) - 1)
        (t0, c0), (t1, c1) = samples[i-1:i+1]
        return c0 + (c1-c0) * (t-t0) / (t1-t0)

    for row in records:
        row["process_cpu_ms"] = (interpolate(row["end"]) - interpolate(row["start"])) * 1000 / row["frames"]


def summary(rows, field):
    values = [row[field] for row in rows if field in row]
    return f"{statistics.median(values):.2f}" if values else "—"


def benchmark():
    results = {}
    overview = []
    for zone, title in ZONES.items():
        data = json.loads((OUT / zone / "timings.json").read_text())
        rows = data["timings"]
        process_costs(zone, rows)
        results[zone] = rows
        for key, label in [("off", "Off"), ("stack", "All 19"), ("custom_stack", "All 19, customized")]:
            match = [row for row in rows if row["case"] == key]
            if not match:
                continue
            cells = "".join(f"<td>{summary(match, f)}</td>" for f in ("process_cpu_ms", "viewport_cpu_ms", "viewport_gpu_ms", "frame_ms"))
            overview.append(f"<tr><th>{title}</th><td>{label}</td>{cells}</tr>")
    rows = results["green_hill"]
    detail = []
    for key, title in EFFECTS.items():
        match = [r for r in rows if r["case"] == key]
        if match:
            cells = "".join(f"<td>{summary(match, f)}</td>" for f in ("process_cpu_ms", "viewport_cpu_ms", "viewport_gpu_ms", "frame_ms"))
            detail.append(f"<tr><th>{escape(title)}</th>{cells}</tr>")
    (OUT / "performance.json").write_text(json.dumps(results, indent=2), encoding="utf-8")
    headings = "<th>Process CPU</th><th>Viewport CPU</th><th>Viewport GPU</th><th>Frame</th>"
    return ('<section id="cost"><h2>Frame cost</h2><p>Stationary Prototype camera, warmed Forward+ renderer, 682 × 480 world, '
            '1280 × 900 output with the usual CRT. Times are milliseconds per frame. Process CPU sums CPU time across threads. '
            'Viewport times sum the backdrop, foreground and composite. Frame and viewport columns use medians. '
            'The storm samples include a flash and delayed rumble through the dummy audio driver. '
            'The customized stack uses 1.65× frequency, 1.3× size, 80% size randomization, −25° hue, 40% sparseness, '
            '80% opacity, 1.6 opacity falloff and a two-second full fade-out.</p>'
            '<div class="scroll"><table><tr><th>Theme</th><th>Weather</th>' + headings + '</tr>' + ''.join(overview) + '</table></div>'
            '<details><summary>Individual effects on Green Hill</summary><div class="scroll"><table><tr><th>Effect</th>'
            + headings + '</tr>' + ''.join(detail) + '</table></div></details></section>')


def main():
    leaf_opacity_sheet()
    for zone in ZONES:
        sheet(zone)
    highlights = [("green_hill", "clouds"), ("ice_cap", "aurora"), ("egg_fleet", "ship"),
                  ("green_hill", "petals"), ("ice_cap", "underwater"), ("egg_fleet", "thunder")]
    board = Image.new("RGB", (1200, 640), "#101923")
    draw = ImageDraw.Draw(board)
    for i, (zone, key) in enumerate(highlights):
        x, y = i % 3 * 400 + 6, i // 3 * 320 + 5
        draw.text((x, y), f"{ZONES[zone]} · {EFFECTS[key]}", font=font(18), fill="white")
        with Image.open(OUT / zone / (key + ".png")) as frame:
            frame.thumbnail((388, 285), Image.Resampling.LANCZOS)
            board.paste(frame, (x, y + 27))
    board.save(OUT / "weather-preview.jpg", quality=92)
    sound = (ROOT / "assets/audio/atmosphere_thunder.tres").read_text()
    pcm = base64.b64decode(re.search(r'PackedByteArray\("([^"]+)"\)', sound)[1])
    with wave.open(str(OUT / "thunder.wav"), "wb") as wav:
        wav.setparams((1, 2, 16000, 0, "NONE", ""))
        wav.writeframes(pcm)
    if "--movies" in sys.argv:
        encode_movies()
    leaf_motion = OUT / "green_hill/motion/leaves-fade.mjpg"
    if {"--movies", "--leaf-fade"}.intersection(sys.argv) and leaf_motion.exists():
        (OUT / "videos").mkdir(exist_ok=True)
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "mjpeg", "-framerate", "24", "-i", str(leaf_motion),
                        "-c:v", "libx264", "-crf", "19", "-pix_fmt", "yuv420p", "-movflags", "+faststart",
                        str(OUT / "videos/leaves-fade.mp4")], check=True)
    sections = []
    for key, title in [*EFFECTS.items(), ("stack", "All effects at full strength")]:
        cards = []
        for zone, level in ZONES.items():
            src = f"{zone}/{key}.png"
            cards.append(f'<figure><figcaption>{level}</figcaption><a href="{src}" data-on="{src}" data-off="{zone}/off.png">'
                         f'<img src="{zone}/{key}-thumb.jpg" width="1280" height="900" loading="lazy" alt="{escape(title)} on {level}"></a></figure>')
        media = ""
        if (OUT / "videos" / (key + ".mp4")).exists():
            media = (f'<video controls playsinline preload="none" poster="videos/{key}.jpg" aria-label="{escape(title)} across all three themes" '
                     f'src="videos/{key}.mp4"></video> <a href="videos/{key}.mp4" download>Download clip</a>')
        elif key == "thunder":
            media = '<audio controls preload="none" src="thunder.wav" aria-label="Thunder roll"></audio>'
        example = {"leaves": ("gold", "Golden leaves with size variation"), "petals": ("sparse", "Sparse petal drifts")}.get(key)
        if example:
            suffix, label = example
            path = f"green_hill/{key}-{suffix}.png"
            if (OUT / path).exists():
                media += f' · <a href="{path}">{label} on Green Hill</a>'
        if key == "leaves" and (OUT / "leaf-opacity.jpg").exists():
            media += ' · <a href="leaf-opacity.jpg">Compare leaf and screen center opacity</a>'
        if key == "leaves" and (OUT / "videos/leaves-fade.mp4").exists():
            media += ' · <a href="videos/leaves-fade.mp4">Watch the two-second fade</a>'
        sections.append(f'<section id="{key}"><h2>{escape(title)}</h2><div class="grid">{"".join(cards)}</div>{media}</section>')
    nav = "".join(f'<a href="#{k}">{escape(v)}</a>' for k, v in EFFECTS.items())
    downloads = " · ".join(f'<a href="{k}-effects.jpg">{v}</a>' for k, v in ZONES.items())
    if (OUT / "weather-clips.zip").exists():
        downloads += ' · <a href="weather-clips.zip" download>Download all 19 clips</a>'
    style = """*{box-sizing:border-box}body{max-width:1560px;margin:0 auto;padding:1rem clamp(.8rem,3vw,3rem);
    background:#101923;color:#eef5f6;font:16px/1.45 system-ui,sans-serif}h1{font-size:clamp(2rem,4vw,3.6rem);margin:.4em 0}
    h2{margin:1.5em 0 .3em}p,figcaption{color:#bfcdd6}a{color:#96e0ce}nav{display:flex;gap:.35rem 1rem;flex-wrap:wrap}
    .grid{display:grid;grid-template-columns:repeat(3,minmax(0,1fr));gap:.6rem}figure{margin:0}figcaption{margin-bottom:.25rem}
    img{display:block;width:100%;height:auto;background:#192736}.controls{position:sticky;top:0;background:#101923ef;padding:.6rem 0;
    border-bottom:1px solid #42505a;z-index:1}input{width:1.2rem;height:1.2rem;vertical-align:middle}section{scroll-margin-top:3.8rem}
    table{border-collapse:collapse;text-align:left}th,td{padding:.35rem .8rem;border-bottom:1px solid #42505a}.scroll{overflow:auto}
    video{display:block;width:100%;aspect-ratio:1440/384;margin:.65rem 0 .2rem;background:#192736}
    details,audio{margin:1rem 0}summary,label{cursor:pointer}@media(max-width:700px){.grid{grid-template-columns:1fr}}"""
    html = ('<!doctype html><html lang="en"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">'
            '<title>Atmosphere Lab weather</title><style>' + style + '</style><main><h1>Atmosphere Lab weather</h1>'
            '<p>19 individual effects on three themes. Each image is an actual Prototype frame. Select a frame for full resolution.</p>'
            f'<p>Contact sheets · {downloads} · <a href="#cost">Frame cost</a></p><nav>{nav}</nav>'
            '<div class="controls"><label><input type="checkbox" id="compare"> Show the stills with weather off</label></div>'
            + ''.join(sections) + benchmark() + '</main><script>document.getElementById("compare").onchange=e=>{'
            'for(const a of document.querySelectorAll("[data-on]")){const s=e.target.checked?a.dataset.off:a.dataset.on;'
            'a.href=s;a.firstElementChild.src=s.replace(".png","-thumb.jpg");}}</script></html>')
    (OUT / "index.html").write_text(html, encoding="utf-8")


if __name__ == "__main__":
    main()
