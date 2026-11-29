"""Build a local gallery linking to untouched, native-resolution game captures."""
from html import escape
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
OUTPUT = ROOT / "test-results/atmosphere-showcase"
VARIANTS = {
    "default": "Green Hill Default",
    "snow": "Snow Hill",
    "sunset": "Sunset Hill",
    "bad-future": "Palmtree Panic · Bad Future",
    "moonlit": "Moonlit Hill",
    "hill-top": "Hill Top",
    "studiopolis": "Studiopolis Premiere",
    "casino-forest": "Casino Forest",
}
VIEWS = {
    "classic": "Classic court — two plungers, original bumpers, flippers and enemies",
    "scoring": "Scoring — terrain ramp, moving bumper, chute, targets, spinner, spring and slingshot",
    "routing": "Routing — switches, gate, diverter, lanes, dash panel and teleporter",
    "traversal": "Traversal — loop, terrain tunnel launcher, raised rail and magnet",
    "overview": "Whole Act — placement overview",
}


def main():
    parts = ["""<!doctype html><html lang="en"><meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Authored atmosphere review</title><style>
body{margin:0;background:#10151d;color:#edf2fa;font:16px system-ui}
header,section{padding:24px}header{max-width:1200px}a{color:#9ddaff}
nav{display:flex;gap:16px;flex-wrap:wrap}figure{margin:24px 0 48px}
img{display:block;width:100%;height:auto}figcaption{padding:12px 0}
h2{scroll-margin-top:16px}summary{cursor:pointer;padding:12px 0}
</style><header id="top"><h1>Authored atmosphere review</h1>
<p>Eight saved atmospheres on the usual curved Act, extended into four courts.
All 22 mechanic types and all 13 decor variants per base theme are included.
Images are untouched 1920 × 1200 game captures. Click an image for its original file.</p>
<p>Use each court to review appearance and readability. These captures do not
establish activation behavior or gameplay difficulty.</p><nav>"""]
    for key, title in VARIANTS.items():
        parts.append(f'<a href="#{key}">{escape(title)}</a>')
    parts.append("</nav></header>")
    for key, title in VARIANTS.items():
        parts.append(f'<section id="{key}"><h2>{escape(title)} · Authored</h2><a href="#top">Back to themes</a>')
        for view, caption in VIEWS.items():
            filename = f"{key}-{view}.png"
            if not (OUTPUT / filename).is_file():
                raise FileNotFoundError(filename)
            act = ROOT / "data/acts/Experiments/atmosphere_review.tres"
            if (OUTPUT / filename).stat().st_mtime < act.stat().st_mtime:
                raise RuntimeError(f"Recapture {filename}: the review Act changed after this screenshot.")
            if view == "overview":
                parts.append("<details><summary>Whole-Act placement overview</summary>")
            parts.append(f'<figure><figcaption>{escape(caption)}</figcaption><a href="{filename}"><img loading="lazy" src="{filename}" alt="{escape(title)} — {escape(caption)}"></a></figure>')
            if view == "overview":
                parts.append("</details>")
        parts.append("</section>")
    parts.append("</html>")
    (OUTPUT / "index.html").write_text("\n".join(parts), encoding="utf-8")
    print(f"Gallery: {OUTPUT / 'index.html'} (40 original captures)")


if __name__ == "__main__":
    main()
