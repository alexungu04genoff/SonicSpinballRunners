"""Bounded Human Element experiments using the Felix Protocol launcher."""
import argparse
import hashlib
import itertools
import json
from pathlib import Path
import shutil
import sys

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent / "felix"))
import run as felix
import report as archive

ROOT = felix.ROOT
OUTPUT = ROOT / "test-results/human"
CHARACTERS = tuple(sorted(x.stem for x in (ROOT / 'data/characters').glob('*.tres')))
# Only this Python process expands Felix's character allowlist.
felix.PARAMETERS["character"] = CHARACTERS
PROFILES = {
    # Min/max latency, signed jitter bound (ms), error %, visual and decision intervals (ticks).
    "original": (0, 0, 0, 0, 1, 1),
    "experienced": (120, 180, 15, 3, 2, 4),
    "regular": (180, 250, 35, 8, 3, 6),
    "casual": (220, 320, 60, 15, 4, 8),
    "beginner": (280, 400, 90, 25, 5, 10),
}
CONFIGS = {"A": ("stock", "stock"), "B": ("stock", "c10"),
           "C": ("open3000", "stock"), "D": ("open3000", "c10"),
           "E": ("open2500", "c10"), "F": ("open3000", "c5")}
LIMITS = {"low": (0, 800), "high": (0, 800), "jitter": (0, 200), "error": (0, 100),
          "visual": (1, 30), "decision": (1, 60), "counter": (0, 60),
          "steering": (0, 1), "launch": (0, 3), "forget": (0, 100)}


def parameters(profile, variant, tune, fixed):
    p = dict(zip(LIMITS, PROFILES[profile]))
    p.update(counter=round(p['jitter'] * .12), steering=p['error'] / 100, launch=1, forget=p['error'])
    if profile == "original" and (tune or variant != "normal"):
        raise ValueError("Original Bro takes no overrides.")
    if variant in ("timing", "delay", "fixed"):
        p.update(error=0, counter=0, steering=0, launch=0, forget=0)
    if variant == "fixed":
        p.update(low=fixed, high=fixed, jitter=0)
    for field in tune:
        name, raw = field.split("=")
        low, high = LIMITS[name]
        value = float(raw) if name in ("steering", "launch") else int(raw)
        if not low <= value <= high:
            raise ValueError(f"{name} outside {low}..{high}")
        p[name] = value
    if p["low"] > p["high"] or p["decision"] < p["visual"]:
        raise ValueError("Check latency range and observation / decision rates.")
    return p


def digest(obj):
    return hashlib.sha256(archive.compact(obj).encode()).hexdigest()


def sources():
    return digest({p.name: hashlib.sha256(p.read_bytes()).hexdigest() for p in HERE.glob("*.gd")})


def teams():
    return digest({p.name: hashlib.sha256(p.read_bytes()).hexdigest()
                   for p in (ROOT / "data/teams").glob("*.tres")})


def verify(row, job):
    if any(row[k] != v for k, v in job.items()):
        raise ValueError("Human manifest changed during play")
    if row["instrumented"]:
        archive.verify_motion(row, row["audit"])
    for a in row["acts"]:
        bins = a["exposure"]
        if [b["ticks"] for b in bins] != a["tiers"]:
            raise ValueError("Exposure clock mismatch")
        for metric, field in (("shots","shots"), ("steered","steering"), ("drains","drains"),
                              ("retries","retries"), ("points","score")):
            if sum(b[metric] for b in bins) != a[field]:
                raise ValueError(f"Act {a['slot']} {field} exposure {sum(b[metric] for b in bins)} vs {a[field]}")
        if (sum(x["refund"] for x in a["losses"]) != a["refunds"]
                or sum(bool(x["rescue"]) for x in a["losses"]) != sum(a["rescues"].values())
                or any(b["hits"] > b["opps"] or b["open"]+b["escaped"]+b["lost"] != b["opps"] for b in bins)):
            raise ValueError("Opportunity or Ball ledger mismatch")
        for p in a["inputs"]["plans"]:
            if (p["decided"] < p["seen"] or p["due"] < p["decided"] + p["delay"]
                    or p["delivered"] not in (None, p["due"])
                    or p["error"] in ("miss","forgot") and p["delivered"] is not None):
                raise ValueError(f"Inconsistent scheduled input {p}")


def arguments():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("--out", type=Path, required=True)
    p.add_argument("--godot", type=Path, default=shutil.which("godot4") or shutil.which("godot")
                   or r"C:\Program Files\Godot\Godot.exe")
    for flag, keys, default in [
        ("profiles", tuple(PROFILES), "regular"), ("configs", tuple(CONFIGS), "D"),
        ("seeds", range(1, 2**31), 18), ("characters", CHARACTERS, "sonic"),
        ("personalities", felix.PARAMETERS["personality"], "felix"),
        ("styles", felix.PARAMETERS["style"], "bro"), ("delays", range(0, 801), 200),
    ]:
        p.add_argument("--" + flag, type=felix.selection(keys), default=[default])
    p.add_argument("--phase", choices=["opening", "challenge", "pilot", "diagnostic", "probe"], default="opening")
    p.add_argument("--variant", choices=["normal", "delay", "timing", "fixed", "no_steer"], default="normal")
    p.add_argument("--tune", action="append", default=[], metavar="KEY=VALUE")
    for name in ("full","plain","trace"):
        p.add_argument("--"+name, action="store_true")
    for name, low, high, default in [("workers",1,3,1), ("minutes",1,90,10), ("limit",1,96,24),
                                     ("seconds",5,7200,None), ("act-seconds",5,1800,240),
                                     ("reserve-mib",1024,65536,1536), ("worker-mib",256,4096,1800)]:
        p.add_argument("--"+name, type=felix.bounded(low, high), default=default)
    a = p.parse_args()
    a.out = a.out.resolve()
    if not a.out.is_relative_to(OUTPUT.resolve()) or a.out == OUTPUT.resolve():
        p.error("Use a new folder below test-results/human.")
    a.seconds = a.seconds or (2700 if a.phase in ("challenge","pilot") else 135)
    a.jobs = []
    a.check_parity = False
    a.audit = not a.plain
    if a.variant != "fixed" and a.delays != [200]:
        p.error("Use --variant fixed with --delays.")
    script = "worker" if a.audit else "plain"
    a.worker = f"res://experiments/pinball_gauntlet/human/{script}.gd"
    a.extension = dict(worker=script, human_sha256=sources())
    for seed, profile, config, character, personality, style, delay in itertools.product(
            a.seeds, a.profiles, a.configs, a.characters, a.personalities, a.styles, a.delays):
        curve, mode = CONFIGS[config]
        job = dict(seed=seed, profile=profile, config=config, character=character, personality=personality,
                   style=style, variant=a.variant, params=parameters(profile,a.variant,a.tune,delay),
                   phase=a.phase, course="demo", curve=curve, mode=mode, trace=a.trace, seconds=a.seconds,
                   act_seconds=a.act_seconds, pilot=a.phase=="pilot", full=a.full, instrumented=a.audit)
        if character not in ("sonic", "tails", "knuckles"):
            # Felix already fingerprints the original trio's Team Sonic definition.
            job["teams_sha256"] = teams()
        job["experiment"] = digest(job)[:16]
        a.jobs.append(job)
        if len(a.jobs) > 96:
            p.error("Plan exceeds 96 jobs")
    def check(row, job):
        if sources() != a.extension["human_sha256"]:
            raise ValueError("Controller or observer changed during run")
        if "teams_sha256" in job and teams() != job["teams_sha256"]:
            raise ValueError("Team definitions changed during run")
        verify(row, job)
    a.verify = check
    return a


if __name__ == "__main__":
    try:
        sys.exit(felix.run(arguments()))
    except (ValueError, KeyError, TypeError, OSError) as exc:
        sys.exit(f"Stopped: {exc}")
