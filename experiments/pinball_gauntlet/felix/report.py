"""Assemble the offline Felix report from checked original runs. No external assets."""
import argparse
import base64
import hashlib
import json
import math
from pathlib import Path

from effects import effects
import run

HERE = Path(__file__).resolve().parent


def read(path):
    return json.loads(path.read_bytes())


def compact(obj):
    return json.dumps(obj, ensure_ascii=False, sort_keys=True, separators=(",", ":"), allow_nan=False)


def roster(directory, count):
    for path in (directory / "batches").glob("*/catalog.json"):
        cards = read(path)
        if len(cards) != count:
            continue
        for card in cards:
            style = "pilot" if card["art"].startswith("res://assets/ui/buddies/pilot/") else "rumble_party"
            name = Path(card["art"]).name
            source = run.ROOT / "assets/ui/buddies" / style / name
            if source.is_file() and source.suffix == ".png":
                card["portrait"] = "data:image/png;base64," + base64.b64encode(source.read_bytes()).decode()
        return cards
    raise ValueError(f"No {count}-Buddy catalogue in the recorded batches")


def trace_check(a, trace):
    frames = trace["frames"]
    if (frames[0][0] != 0 or frames[-1][0] != a["ticks"] or frames[-1][3] != a["score"]
            or frames[-1][11:13] != [a["shots"], a["specials"]]
            or any(len(f) != 13 + 2 * len(trace["pads"]) for f in frames)):
        raise ValueError(f"Trace does not match Act {a['slot']}")


def highlights(rows, n):
    # Choose examples from the same runs, keeping only a bounded sample in the HTML.
    candidates = [(i, a["slot"], a) for i, r in enumerate(rows) for a in r["acts"] if "recording" in a]
    selected = {}
    if candidates:
        for metric in (lambda a: sum(a["rescues"].values()), lambda a: a["refunds"],
                       lambda a: a["chain"], lambda a: a["speed"] or 0,
                       lambda a: 1 / max(.01, a["seconds"]) if a["cleared"] else 0,
                       lambda a: sum(a["contributions"].values()),
                       lambda a: a["specials"], lambda a: a["shots"],
                       lambda a: len(a["stalls"]), lambda a: a["drains"] if not a["cleared"] else 0):
            i, slot, a = max(candidates, key=lambda x: metric(x[2]))
            if metric(a) > 0:
                selected[i, slot] = a
        for i, r in enumerate(rows):
            pool = [a for a in r["acts"] if "recording" in a]
            if pool:
                a = max(pool, key=lambda a: (not a["cleared"], a["peak"], a["specials"], a["slot"]))
                selected[i, a["slot"]] = a
    clips = []
    for (i, slot), a in list(selected.items())[:n]:
        r = rows[i]
        clip = a["recording"].copy()
        clip.update(run=i, slot=slot, board=a["board"], target=a["target"],
                    outcome="cleared" if a["cleared"] else ("out" if r["outcome"] == "defeat" else "limit"),
                    repeat={"stalls": a["stalls"]}, character=r["character"], seed=r["seed"],
                    mode=r["mode"], style=r["style"], personality=r["personality"])
        clips.append(clip)
    return clips


def verify_audit(path, control, meta):
    baseline, instrument = read(control / "metadata.json"), read(path / "metadata.json")
    if baseline.get("audit") or not instrument.get("audit"):
        raise ValueError("Expected instrumented folder followed by plain controls.")
    for m in (baseline, instrument):
        if any(m[k] != meta[k] for k in ("source_sha256", "godot_sha256", "hz")):
            raise ValueError("Audit and controls require the same engine and game.")
    plain = {run.key(r): r for r in run.read_runs(control / "runs.jsonl")}
    result = []
    for r in run.read_runs(path / "runs.jsonl"):
        measurements = r.pop("audit")
        original = plain[run.key(r)]
        if {k: v for k, v in original.items() if k != "max_nodes"} != {k: v for k, v in r.items() if k != "max_nodes"}:
            raise ValueError(f"Observation changed gameplay or measurements for {run.key(r)}")
        verify_motion(r, measurements)
        print(f"Matched control {run.key(r)} · {r['ticks']} ticks")
        for a in r["acts"]:
            a.pop("recording", None)
        r["audit"] = measurements
        result.append(r)
    return result


def verify_motion(row, measurements):
    shots, launches = measurements["shots"], measurements["launches"]
    def vector(v):
        return isinstance(v, list) and len(v) == 2 and all(math.isfinite(x) for x in v)

    def same_angle(actual, expected):
        return abs(math.remainder(actual - math.degrees(expected), 360)) < .001

    if len(shots) != min(500, sum(a["shots"] for a in row["acts"])):
        raise ValueError("Missing shot contacts")
    if len(launches) != min(150, sum(len(a["charges"]) for a in row["acts"])):
        raise ValueError("Missing launch requests")
    requests = [(a["slot"], charge) for a in row["acts"] for charge in a["charges"]]
    for event, (slot, percent) in zip(launches, requests):
        if (event["slot"] != slot or not 0 <= event["intent"] <= 1
                or abs(100 * event["controller_charge"] - percent) > .50001):
            raise ValueError("Launch intent or controller reading inconsistent with Act")
        if event["status"] == "pending":
            continue
        if not (0 <= event["charge"] <= 1 and event["release_tick"] >= event["tick"]
                and event["status"] in ("weak", "exit", "blocked")
                and event["rollback"] == (event["status"] != "exit")):
            raise ValueError("Invalid launch release")
        if event["status"] == "exit":
            v, tangent = event["exit_velocity"], event["expected"]
            if not (vector(v) and vector(tangent) and vector(event["next_velocity"])
                    and math.isclose(math.hypot(*v), event["exit_speed"], abs_tol=.001)
                    and math.isclose(math.hypot(*tangent), 1, abs_tol=.0001)
                    and same_angle(event["angle"], math.atan2(v[1], v[0]))
                    and (event["error_deg"] is None and event["exit_speed"] < .0001
                         or event["error_deg"] is not None and same_angle(
                             event["error_deg"], math.atan2(v[1], v[0]) - math.atan2(tangent[1], tangent[0])))):
                raise ValueError("Invalid exit vector")
    for event in shots:
        if not (0 <= event["fraction"] <= 1 and event["mass"] > 0
                and all(vector(event[k]) for k in ("prior", "incoming", "impulse", "contact", "assisted", "result"))
                and all(abs(v + j / event["mass"] - u) < .001 for v, j, u in
                        zip(event["incoming"], event["impulse"], event["assisted"]))):
            raise ValueError("Invalid impulse decomposition")
    for event in measurements["forecasts"]:
        if not (vector(event["actual"]) and vector(event["predicted"])
                and math.isclose(math.dist(event["actual"], event["predicted"]), event["error"], abs_tol=.001)):
            raise ValueError("Invalid forecast distance")


def build(args):
    meta = read(args.directory / "metadata.json")
    digest = hashlib.sha256()
    identifiers = set()

    def cohort(folders):
        rows = []
        for folder in folders:
            other = read(folder / "metadata.json")
            if other.get("audit") or any(other[k] != meta[k] for k in ("source_sha256", "godot_sha256", "hz")):
                raise ValueError("Keep instrumentation and different engine/source versions separate.")
            for r in run.read_runs(folder / "runs.jsonl"):
                if run.key(r) in identifiers or r["full"]:
                    raise ValueError("Duplicate or full-assembly parity row in study.")
                identifiers.add(run.key(r))
                for a in r["acts"]:
                    a["effects"] = effects(a)
                    if r["trace"]:
                        trace_check(a, a["recording"])
                rows.append(r)
        return sorted(rows, key=run.key)

    runs = cohort([args.directory, *args.include])
    if not runs:
        raise ValueError("No complete records yet.")
    screen = cohort(args.screen)
    if len({r["roster"] for r in runs + screen}) != 1:
        raise ValueError("Generate pilot and production reports separately.")
    clips = highlights(runs, args.clips)
    for group in (runs, screen):
        digest.update(b"\n")
        for r in group:
            digest.update(compact(r).encode())
            for a in r["acts"]:
                a.pop("recording", None)
    audit = [r for pair in args.audit for r in verify_audit(*pair, meta)]
    if len({run.key(r) for r in audit}) != len(audit) or any(r["roster"] != runs[0]["roster"] for r in audit):
        raise ValueError("Duplicate or incompatible motion audit")
    evidence = digest.hexdigest()
    print(f"{len(runs)} starts · {len(screen)} opening windows · {len(clips)} clips · SHA-256 {evidence}")
    verdict = []
    if args.study:
        article = read(HERE / "study.json")
        if article["evidence"] != evidence:
            raise ValueError("Findings require the exact measured tournament and opening windows.")
        verdict = article["verdict"]
    data = dict(meta=dict(meta, evidence=evidence), runs=runs, clips=clips, screen=screen, audit=audit,
                catalog=roster(args.directory, runs[0]["roster"]), verdict=verdict,
                boards=read(HERE.parent / "boards.json"),
                notes=[
                    dict(title="Clock and course", body="Each start plays a single seven-Zone Challenge with Green Hill throughout. Gameplay time excludes serves, draft thinking and checkpoint transfers. Safety clocks count physics ticks. The fixed route changes only the planner order and aligned offsets."),
                    dict(title="Physical Rings", body="Respawns can score again. Only distinct physical sources on a cleared Act enter the reroll bank. Virtual Rings never pay for rerolls. Reroll prices reset with each draft."),
                    dict(title="Evidence limits", body="Matched jobs share the chosen inputs. Later paths, draft eligibility and time at risk can change. Survivors get more chances to buy, use and upgrade Buddies. Automated actions cannot establish how the game feels.")
                ])
    viewer = (HERE.parent / "trace.js").read_text(encoding="utf-8")
    viewer = viewer.replace('trace.matched ? "Matched rerun" : "Separate rerun"', '"Original · Act " + trace.slot')
    viewer = viewer.replace('title(trace.style)', 'title(trace.style) + " / " + title(trace.personality)')
    html = (HERE / "dashboard.html").read_text(encoding="utf-8")
    html = html.replace("/* replay viewer */", viewer).replace("/* evidence */", compact(data).replace("<", "\\u003c"))
    if not args.directory.resolve().is_relative_to((run.ROOT / "test-results/felix").resolve()):
        raise ValueError("Report output must stay under test-results/felix.")
    target = args.directory / "index.html"
    target.write_text(html, encoding="utf-8")
    print(target.resolve())


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("directory", type=Path)
    parser.add_argument("--include", type=Path, nargs="+", default=[])
    parser.add_argument("--screen", type=Path, nargs="+", default=[])
    parser.add_argument("--audit", type=Path, nargs=2, action="append", default=[], metavar=("OBSERVED", "CONTROL"))
    parser.add_argument("--study", action="store_true")
    parser.add_argument("--clips", type=int, choices=range(0, 33), default=18, metavar="0..32")
    build(parser.parse_args())
