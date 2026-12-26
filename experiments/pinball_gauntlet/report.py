"""Build a self-contained offline dashboard from validated gauntlet rows."""
import argparse
import hashlib
import json
from pathlib import Path

from run import CHARACTERS, MODES, STYLES, demo_order, key, validate

LAB = Path(__file__).parent


def read_json(path):
    return json.loads(path.read_text(encoding="utf-8"))


def read_rows(directory):
    meta = read_json(directory / "metadata.json")
    if meta["parity"] or meta["hz"] != 120:
        raise ValueError("Select tournament or pilot output, excluding parity checks.")
    rows = {}
    boards = {}
    for line in (directory / "trials.jsonl").read_bytes().splitlines():
        row = json.loads(line)
        validate(row)
        board = int(row["board"])
        if (row["full"] or row["attempt"] != 3 or row["seconds"] != meta["seconds"]
                or board not in range(1, 31) or board != row["board"]
                or row["style"] not in STYLES or row["mode"] not in MODES
                or row["character"] not in CHARACTERS
                or row.get("trace", False) != meta["trace"] or key(row) in rows
                or boards.setdefault(board, row["fingerprint"]) != row["fingerprint"]
                or row["elapsed"] > row["ticks"] / 120 + 0.02
                or row["physics"]["combo_boost"] != 10):
            raise ValueError(f"Inconsistent trial {key(row)}")
        rows[key(row)] = row
    if not rows:
        raise ValueError("No complete trials available yet.")
    return meta, rows


def compact(data):
    return json.dumps(data, ensure_ascii=False, sort_keys=True, separators=(",", ":"), allow_nan=False)


def check_origin(meta, other):
    if any(other[k] != meta[k] for k in ("source_sha256", "godot_sha256", "seconds")):
        raise ValueError("Source, Godot or time limit differs between experiments.")


def build(directory, clips, study, route=None, rescue=None, checks=(), extended=None, include=()):
    meta, rows = read_rows(directory)
    if meta["trace"] or meta.get("route"):
        raise ValueError("Select the tournament as primary input. Use --route and --clips for follow-ups.")
    fingerprints = {r["board"]: r["fingerprint"] for r in rows.values()}
    for folder in include:
        other, additional = read_rows(folder)
        check_origin(meta, other)
        if other["trace"] or other.get("route") or rows.keys() & additional.keys():
            raise ValueError("Only disjoint tournament samples can be combined.")
        for r in additional.values():
            if fingerprints.setdefault(r["board"], r["fingerprint"]) != r["fingerprint"]:
                raise ValueError("Board changed between samples.")
        rows.update(additional)
    data = {"meta": meta, "boards": read_json(LAB / "boards.json"),
            "rows": [rows[k] for k in sorted(rows)], "clips": [], "study": None,
            "route": [], "rescue": [], "checks": [], "extended": []}
    digest = hashlib.sha256(compact(data["rows"]).encode()).hexdigest()
    print(f"{len(rows)} distinct trials · evidence SHA-256 {digest}")
    if study:
        article = read_json(LAB / "study.json")
        if article["evidence"] != digest:
            raise ValueError("Published recommendations require the original, complete evidence.")
        data["study"] = article
    if route:
        other, followup = read_rows(route)
        check_origin(meta, other)
        order = demo_order()
        if not study or other.get("route") != order or len(followup) != 63:
            raise ValueError("Use the complete 21-Act route with --study.")
        for r in followup.values():
            if (r["board"] != order[int(r["slot"]) - 1] or r["seed"] != 42
                    or r["mode"] != "stock" or r["style"] != "bro"):
                raise ValueError("Unexpected route trial.")
            data["route"].append(r)
    if checks:
        expected = {(board, slot, character, seed)
                    for board, slot in ((17, 12), (21, 12), (6, 18), (12, 20))
                    for character in CHARACTERS for seed in (106, 409, 808)}
        for folder in checks:
            other, followup = read_rows(folder)
            check_origin(meta, other)
            for r in followup.values():
                identity = (r["board"], r["slot"], r["character"], r["seed"])
                if (not study or other["trace"] or r["mode"] != "stock"
                        or r["style"] != "bro" or identity not in expected):
                    raise ValueError("Unexpected or duplicate slot check.")
                expected.remove(identity)
                data["checks"].append(r)
        if expected:
            raise ValueError("Missing follow-up trials for slots 12, 18 or 20.")
    if extended:
        other, followup = read_rows(extended)
        check_origin(dict(meta, seconds=90), other)
        expected = {key(dict(r, seconds=90)) for r in data["checks"] if r["board"] in (6, 12)}
        if other["trace"] or set(followup) != expected:
            raise ValueError("Expected 90-second repeats of both late slot checks.")
        data["extended"] = list(followup.values())
    if rescue:
        check_origin(meta, read_json(rescue / "metadata.json"))
        probe = read_json(rescue / "rescue.json")
        if not study or not probe["complete"]:
            raise ValueError("Use the complete first-stall probe with --study.")
        for pair in probe["pairs"]:
            if rows[key(pair)]["stalls"][0] != pair["flag"] or pair["control"]["start"] != pair["pulse"]["start"]:
                raise ValueError("Mismatched first-stall probe.")
            data["rescue"].append(pair)
    for folder in clips:
        other, replays = read_rows(folder)
        check_origin(meta, other)
        if not other["trace"]:
            raise ValueError(f"Incompatible recordings in {folder}")
        for k, row in replays.items():
            trace = row.pop("recording")
            row.pop("trace")
            if k not in rows or row["fingerprint"] != rows[k]["fingerprint"]:
                raise ValueError(f"No corresponding tournament trial for {k}")
            # The seed controls the policy, but Godot trajectories can diverge.
            # Never substitute a later recording for the tournament measurement.
            trace["repeat"] = row
            trace["matched"] = row == rows[k]
            if not trace["matched"]:
                print(f"Separate rerun, different measurements: {k}")
            frames = trace["frames"]
            if (frames[0][0] != 0 or frames[-1][0] != row["ticks"] or frames[-1][3] != row["score"]
                    or frames[-1][11:13] != [row["shots"], row["specials"]]
                    or any(len(f) != 13 + 2 * len(trace["pads"]) for f in frames)):
                raise ValueError(f"Incomplete motion samples for {k}")
            data["clips"].append(trace)
    html = (LAB / "dashboard.html").read_text(encoding="utf-8")
    html = html.replace("/* replay viewer */", (LAB / "trace.js").read_text(encoding="utf-8"))
    html = html.replace("/* evidence */", compact(data).replace("<", "\\u003c"))
    target = directory / "index.html"
    target.write_text(html, encoding="utf-8")
    print(f"{len(data['clips'])} recorded reruns · {sum(c['matched'] for c in data['clips'])} exact matches · {target}")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("directory", type=Path)
    parser.add_argument("--include", nargs="+", type=Path, default=[],
                        help="Also include disjoint trial sets with identical engine, sources and time cap.")
    parser.add_argument("--clips", nargs="+", type=Path, default=[])
    parser.add_argument("--study", action="store_true", help="Include the original demo proposal and findings.")
    parser.add_argument("--route", type=Path)
    parser.add_argument("--rescue", type=Path)
    parser.add_argument("--checks", nargs="+", type=Path, default=[])
    parser.add_argument("--extended", type=Path)
    args = parser.parse_args()
    build(args.directory, args.clips, args.study, args.route, args.rescue, args.checks, args.extended, args.include)
