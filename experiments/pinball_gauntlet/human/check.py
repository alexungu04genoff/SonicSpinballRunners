"""Falsifiable checks on recorded schedules, actual shot signals and controls."""
import argparse
from collections import Counter

import build
import lab


def verify_schedule(r):
    ticks = plans = assigned = 0
    shots = Counter((s["slot"],s["tick"]) for s in r["audit"]["shots"])
    for a in r["acts"]:
        c = a["inputs"]
        flips = [p for p in c["plans"] if p["kind"] == "flip"]
        if c["dropped_logs"] or len(flips) != c["flips"] or sum(
                p["delivered"] is not None for p in flips) != c["delivered"]:
            raise ValueError("Incomplete flipper command log")
        for p in c["plans"]:
            plans += 1
            if p["delivered"] is not None and not 0 <= p["delivered"] < a["ticks"]:
                raise ValueError("Input outside Act")
            if p["kind"] == "launch":
                continue
            spec = r["params"]
            if p["decided"] - p["seen"] >= spec["visual"]:
                raise ValueError("Stale visual sample")
            if p["kind"] != "flip" or r["profile"] == "original":
                continue
            if not (spec["low"]*.12 - 1e-5 <= p["delay"] < spec["high"]*.12+1.00001
                    and abs(p["jitter"]) <= spec["jitter"]*.12 + .50001
                    and p["predicted"] >= p["seen"]):
                raise ValueError("Invalid sampled reaction or prediction")
            earliest = p["decided"] + p["delay"]
            due = max(earliest,p["predicted"]+p["jitter"])
            if r["variant"] == "delay":
                if p["predicted"] != p["seen"]:
                    raise ValueError("Anticipation in the reactive control")
                due = earliest + max(0,p["jitter"])
            if due != p["due"] or p["hold"] not in (3,7,19):
                raise ValueError("Movement changed after commitment")
        for p in flips:
            if p["shot"] is None:
                continue
            key = a["slot"],p["shot"] + ticks
            if (not shots[key] or p["delivered"] is None
                    or not 0 < p["shot"] - p["delivered"] <= p["hold"]):
                raise ValueError("Assigned shot lacks a matching physical event")
            shots[key] -= 1
            assigned += 1
        ticks += a["ticks"]
    return plans, assigned, sum(shots.values())


def compare_plain(rows, folder, meta):
    if build.signatures(build.check_folder(folder)) != build.signatures(meta):
        raise ValueError("Control worker came from a different build")
    paired = 0
    for plain in lab.felix.read_runs(folder/"runs.jsonl"):
        if plain["instrumented"]:
            raise ValueError("Expected uninstrumented control")
        def stripped(row):
            return {k:v for k,v in row.items() if k not in ("audit","max_nodes","instrumented","experiment")}
        if sum(stripped(row) == stripped(plain) for row in rows) != 1:
            raise ValueError("Unmatched Motion Audit control")
        paired += 1
    if not paired:
        raise ValueError("No control jobs")
    print("Exact on/off Motion Audit pairs",paired)


def compare_felix(rows, folder, meta):
    reference = lab.archive.read(folder/"metadata.json")
    if any(reference[k] != meta[k] for k in ("source_sha256","godot_sha256","hz")):
        raise ValueError("Different build of Felix")
    paired = 0
    for ref in lab.felix.read_runs(folder/"runs.jsonl"):
        for r in rows:
            if r["profile"] != "original" or r["phase"] != "opening":
                continue
            if any(r[k] != ref[k] for k in (*lab.felix.PARAMETERS,"order","targets","physics","roster")):
                continue
            for a,b in zip(ref["acts"][:3],r["acts"][:3]):
                if not a["cleared"] or not b["cleared"]:
                    break
                if any(a[k] != b[k] for k in a if k != "recording"):
                    raise ValueError(f"Different legacy fields on {r['config']} Act {a['slot']}")
                paired += 1
    if not paired:
        raise ValueError("No matching original Acts")
    print("Exact Felix Act ledgers",paired)


if __name__ == "__main__":
    from pathlib import Path
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("folders",type=Path,nargs="+")
    p.add_argument("--plain",type=Path)
    p.add_argument("--felix",type=Path)
    args = p.parse_args()
    meta = build.check_folder(args.folders[0])
    rows = [r for f in args.folders for r in build.audit_rows(f)]
    if not rows:
        raise ValueError("No finished jobs")
    log = list(zip(*(verify_schedule(r) for r in rows)))
    print("Jobs, plans, shot links, unlinked physical shots",len(rows),*(sum(x) for x in log))
    if args.plain:
        compare_plain(rows,args.plain,meta)
    if args.felix:
        compare_felix(rows,args.felix,meta)
