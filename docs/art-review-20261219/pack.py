"""Pack this snapshot as one standalone HTML file using Python 3."""
import argparse
import base64
import json
from pathlib import Path


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("destination", type=Path, help="New HTML file to create")
    args = parser.parse_args()
    root = Path(__file__).resolve().parent
    template = (root / "index.html").read_text(encoding="utf-8")
    index = (root / "media.js").read_text(encoding="utf-8")
    media = json.loads(index.split("=", 1)[1].strip().rstrip(";"))
    with args.destination.open("x", encoding="utf-8", newline="\n") as out:
        out.write(template.split('<script src="media.js">', 1)[0])
        for key, name in media.items():
            path = root / name
            subtype = "svg+xml" if path.suffix == ".svg" else "webp"
            payload = base64.b64encode(path.read_bytes()).decode("ascii")
            out.write(f'<script type="application/octet-stream" id="i-{key}">')
            out.write(f'data:image/{subtype};base64,{payload}</script>\n')
        for script in ("measurements", "guide", "review"):
            text = (root / (script + ".js")).read_text(encoding="utf-8")
            if script == "review":
                text = text.replace("reviewMedia[k]", "el('i-'+k)?.textContent")
            out.write("<script>\n" + text.replace("</", "<\\/") + "</script>\n")
        out.write("</body></html>\n")


if __name__ == "__main__":
    main()
