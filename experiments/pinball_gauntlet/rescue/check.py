"""Reproduce early Bro stalls, then try one left/right steering sequence per first flag."""

import argparse
import hashlib
import json
import math
from pathlib import Path
import shutil
import subprocess
import sys
import time

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent))
import run
from report import read_rows


def verify(source, row, pulse):
    evidence = row.pop("probe")
    flag = source["stalls"][0]
    if (row.pop("pulse") != pulse or row.pop("flag") != flag or row["stalls"][:1] != [flag]
            or not evidence or evidence["start"]["tick"] != flag[0]
            or row["fingerprint"] != source["fingerprint"]):
        raise ValueError(f"Stall did not reproduce for {run.key(source)}")
    start = evidence["start"]
    # The original flag stores a rounded anchor, not the instantaneous position.
    if math.hypot(start["x"] - flag[1], start["y"] - flag[2]) > 1.5 * start["radius"] + math.sqrt(0.5):
        raise ValueError(f"Ball outside the recorded stall area for {run.key(source)}")
    if not pulse and row != source:
        raise ValueError(f"Control diverged from cup evidence for {run.key(source)}")
    if pulse and (not evidence["commands"] or evidence["delivered"] != evidence["commands"]):
        raise ValueError(f"Router did not confirm the requested pulses for {run.key(source)}")
    if evidence["observed"] < 180 and not evidence["reset"] and row["outcome"] != "cleared":
        raise ValueError(f"Incomplete observation for {run.key(source)}")
    evidence["escaped"] = evidence["crossed_at"] is not None and not evidence["reset"]
    evidence.update({field: row[field] for field in ("outcome", "drains", "retries", "score", "ticks")})
    return evidence


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("cup", type=Path)
    parser.add_argument("--out", type=Path, required=True, help="New isolated output directory")
    parser.add_argument("--minutes", type=int, choices=range(1, 11), default=5)
    parser.add_argument("--godot", default=shutil.which("godot4") or shutil.which("godot")
                        or r"C:\Program Files\Godot\Godot.exe")
    args = parser.parse_args()
    args.out = args.out.resolve()
    args.godot = Path(shutil.which(args.godot) or args.godot).resolve()
    meta, rows = read_rows(args.cup)
    if meta["trace"] or not 5 <= meta["seconds"] <= 120:
        parser.error("Use an ordinary tournament output directory.")
    eligible = [r for _, r in sorted(rows.items()) if r["style"] == "bro" and r["mode"] == "stock"
                and r["slot"] == 1 and r["stalls"] and r["stalls"][0][0] + 180 < r["seconds"] * 120]
    if not eligible:
        parser.error("No eligible first stalls with a 1.5 s observation window.")
    args.plan, args.trace, args.seconds = "rescue", False, meta["seconds"]
    args.out.mkdir(parents=True, exist_ok=False)
    (args.out / "batches").mkdir()
    source = run.metadata(args)
    current = json.loads((args.out / "metadata.json").read_bytes())
    if source != meta["source_sha256"] or current["godot_sha256"] != meta["godot_sha256"]:
        parser.error("Use the same gameplay source and Godot binary as the cup.")
    probe = HERE / "probe.gd"
    digest = hashlib.sha256(probe.read_bytes()).hexdigest()
    pairs = []
    summary = {"eligible": len(eligible), "probe_sha256": digest, "pairs": pairs}
    selection = eligible[:20]
    deadline = time.monotonic() + 60 * args.minutes
    for offset in range(0, len(selection), 5):
        group = selection[offset:offset + 5]
        jobs = [dict({k: row[k] for k in run.FIELDS}, flag=row["stalls"][0], pulse=pulse)
                for row in group for pulse in (False, True)]
        if time.monotonic() >= deadline:
            break
        process, jobs, output = run.launch(args, 0, jobs, script="res://experiments/pinball_gauntlet/rescue/probe.gd")
        interrupted = False
        try:
            process.wait(timeout=max(0, deadline - time.monotonic()))
        except subprocess.TimeoutExpired:
            interrupted = True
        finally:
            if process.poll() is None:
                process.kill()
                process.wait()
        reruns = run.collect(process, jobs, output, interrupted)
        if run.source_hash() != source or hashlib.sha256(probe.read_bytes()).hexdigest() != digest:
            raise ValueError("Source changed during play.")
        for original, control, intervention in zip(group, reruns[::2], reruns[1::2]):
            baseline = verify(original, control, False)
            pulse = verify(original, intervention, True)
            if baseline["start"] != pulse["start"]:
                raise ValueError(f"Different initial states for {run.key(original)}")
            pair = {k: original[k] for k in run.FIELDS}
            pair.update(flag=original["stalls"][0], control=baseline, pulse=pulse)
            pairs.append(pair)
            print(f"Board {int(pair['board'])} {pair['character']} seed {int(pair['seed'])} | "
                  f"escaped: control={baseline['escaped']}, pulse={pulse['escaped']}", flush=True)
        summary["complete"] = len(pairs) == len(selection)
        (args.out / "rescue.json").write_text(json.dumps(summary, indent=2) + "\n", encoding="utf-8")
    print(f"{len(pairs)}/{len(selection)} verified pairs from {len(eligible)} eligible trials.")
    return 0 if len(pairs) == len(selection) else 3


if __name__ == "__main__":
    sys.exit(main())
