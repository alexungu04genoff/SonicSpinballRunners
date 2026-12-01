"""Summarize matched backend captures; Pillow and NumPy are analysis-only dependencies."""
import argparse
import json
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont


def pixels(path):
    return np.asarray(Image.open(path).convert("RGB"), dtype=np.float64) / 255.0


def region(data):
    # Fixed lower-court region in the canonical 1440 x 1000 classic view.
    # Includes floor, Rings and a bumper; excludes sky and distant scenery.
    return data[380:880, 590:890]


def metrics(data):
    p = region(data)
    luma = p @ np.array([0.2126, 0.7152, 0.0722])
    return {"mean_luma": float(luma.mean()), "median_luma": float(np.median(luma)),
            "p10_luma": float(np.quantile(luma, .1)), "p90_luma": float(np.quantile(luma, .9)),
            "clipped_channel_fraction": float(np.any(p >= 254 / 255, axis=2).mean())}


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("before", type=Path)
    parser.add_argument("--after", type=Path)
    parser.add_argument("--paired", type=Path, help="Same-instance captures made with -CompareResponse")
    parser.add_argument("--output", type=Path, required=True)
    parser.add_argument("--verify", action="store_true", help="Verify receipts, same-instance Forward+ pixels and readability")
    args = parser.parse_args()
    args.output.mkdir(parents=True, exist_ok=True)
    rows = {}
    themes = ["casino_night", "ice_cap", "aquarium_park", "egg_fleet"]
    verification = []
    for theme in themes:
        rows[theme] = {}
        for renderer in ["forward_plus", "gl_compatibility"]:
            directory = args.before / renderer / theme
            for path in directory.glob("*-classic.png"):
                rows[theme][renderer + "/" + path.stem] = metrics(pixels(path))
        if args.after:
            path = args.after / "gl_compatibility" / theme / "production-classic.png"
            if path.exists():
                rows[theme]["after/production-classic"] = metrics(pixels(path))
        if args.paired:
            for renderer in ["forward_plus", "gl_compatibility"]:
                for label in ["production", "uncorrected"]:
                    path = args.paired / renderer / theme / f"{label}-classic.png"
                    if path.exists():
                        rows[theme][f"paired/{renderer}/{label}"] = metrics(pixels(path))
        if args.verify:
            if not args.after or not args.paired:
                raise ValueError("--verify requires --after and --paired")
            receipts = [json.loads((directory / renderer / theme / "manifest.json").read_text())
                        for directory in [args.before, args.after]
                        for renderer in ["forward_plus", "gl_compatibility"]]
            assert all(r["complete"] for r in receipts), (theme, "incomplete capture")
            for key in ["source_sha256", "act_fingerprint", "atmosphere"]:
                assert all(r["receipt"][key] == receipts[0]["receipt"][key] for r in receipts), (theme, key)
            separate_run_differences = {}
            for filename in ["production-classic.png", "production-scoring.png", "off-classic.png"]:
                states = [next(f["state"] for f in r["frames"] if f["image"] == filename) for r in receipts]
                assert all(s == states[0] for s in states), (theme, filename, "unmatched camera/gameplay")
                reference = pixels(args.before / "forward_plus" / theme / filename)
                final = pixels(args.after / "forward_plus" / theme / filename)
                changed = int(np.any(reference != final, axis=2).sum())
                # EnemyRuntime.roll_skins uses an independent RNG. Keep the
                # original pre-edit evidence and report this confound rather
                # than masking pixels or treating different models as lighting.
                separate_run_differences[filename] = {"changed_pixels": changed,
                    "mean_absolute_rgb_error": float(np.abs(reference - final).mean())}
            paired_receipts = [json.loads((args.paired / renderer / theme / "manifest.json").read_text())
                               for renderer in ["forward_plus", "gl_compatibility"]]
            for r in paired_receipts:
                assert r["complete"], (theme, "incomplete paired capture")
                for key in ["source_sha256", "act_fingerprint", "atmosphere"]:
                    assert r["receipt"][key] == receipts[0]["receipt"][key], (theme, key)
            restoration = {}
            for renderer, receipt in zip(["forward_plus", "gl_compatibility"], paired_receipts):
                directory = args.paired / renderer / theme
                for section in ["classic", "scoring"]:
                    names = [f"production-{section}.png", f"uncorrected-{section}.png"]
                    states = [next(f["state"] for f in receipt["frames"] if f["image"] == name) for name in names]
                    assert states[0] == states[1], (theme, renderer, "paired state changed")
                    if renderer == "forward_plus":
                        assert np.array_equal(pixels(directory / names[0]), pixels(directory / names[1])), (theme, "Forward+ response changed pixels")
                delta = np.abs(pixels(directory / "production-classic.png") - pixels(directory / "restored-classic.png"))
                restoration[renderer] = {"changed_pixels": int(np.any(delta != 0, axis=2).sum()),
                    "max_rgb_error": float(delta.max()), "mean_absolute_rgb_error": float(delta.mean())}
                # The original GL Aquarium run varied in 24 distant pixels by
                # <=2/255; a repeat was exact. Bound this recorded 8-bit noise,
                # not whole-scene drift. Forward+ remains an exact assertion.
                if renderer == "forward_plus":
                    assert not delta.any(), (theme, renderer, "response restore drifted")
                else:
                    assert delta.max() <= 3 / 255 and delta.mean() < .01 / 255, (theme, renderer, "response restore drifted")
            reference = rows[theme]["forward_plus/production-classic"]["mean_luma"]
            before_error = abs(rows[theme]["gl_compatibility/production-classic"]["mean_luma"] - reference)
            after_error = abs(rows[theme]["after/production-classic"]["mean_luma"] - reference)
            assert after_error < before_error * .35, (theme, "insufficient readability improvement", after_error, before_error)
            verification.append({"theme": theme, "matched": True, "forward_plus_changed_pixels": 0,
                                 "separate_process_forward_plus_differences": separate_run_differences,
                                 "response_restoration": restoration,
                                 "before_luma_error": before_error, "after_luma_error": after_error})
    (args.output / "image-metrics.json").write_text(json.dumps(rows, indent=2) + "\n")
    if args.verify:
        (args.output / "verification.json").write_text(json.dumps(verification, indent=2) + "\n")
    columns = [(args.before, "forward_plus", "Forward+ reference"),
               (args.before, "gl_compatibility", "Compatibility before")]
    if args.after:
        columns.append((args.after, "gl_compatibility", "Compatibility after"))
    width, height = 480, 334
    sheet = Image.new("RGB", (len(columns) * width, 65 + len(themes) * (height + 30)), "#121923")
    draw = ImageDraw.Draw(sheet)
    font = ImageFont.truetype("C:/Windows/Fonts/segoeui.ttf", 19)
    for col, (_, _, label) in enumerate(columns):
        draw.text((col * width + 10, 15), label, font=font, fill="white")
    for row, theme in enumerate(themes):
        y = 60 + row * (height + 30)
        for col, (directory, renderer, _) in enumerate(columns):
            draw.text((col * width + 10, y), theme.replace("_", " "), font=font, fill="white")
            filename = "production-classic.png"
            if args.paired:
                directory = args.paired
                if col == 1:
                    filename = "uncorrected-classic.png"
            path = directory / renderer / theme / filename
            if path.exists():
                sheet.paste(Image.open(path).convert("RGB").resize((width, height), Image.Resampling.LANCZOS),
                            (col * width, y + 28))
    sheet.save(args.output / "backend-comparison.jpg", quality=94, subsampling=0)
    print(json.dumps(rows, indent=2))


if __name__ == "__main__":
    main()
