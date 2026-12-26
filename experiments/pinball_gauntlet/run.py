"""Launch bounded, resumable batches of real Godot play in isolated user directories."""

import argparse
import hashlib
import itertools
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys
import time
import uuid

ROOT = Path(__file__).resolve().parents[2]
STYLES = ("bro", "guard", "chase", "rush")
CHARACTERS = {"sonic": "speed", "tails": "fly", "knuckles": "power"}
MODES = ("stock", "combo", "gravity", "coast")
FIELDS = ("board", "style", "character", "mode", "slot", "seed", "seconds", "full", "attempt")
BATCH = 16


def selection(choices, convert=str):
    def parse(value):
        items = [convert(part.strip()) for part in value.split(",")]
        if len(set(items)) != len(items) or any(item not in choices for item in items):
            raise argparse.ArgumentTypeError(f"Unknown or repeated selection: {value}")
        return items
    return parse


def arguments():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("plan", choices=("pilot", "parity", "matrix", "contrasts", "route"))
    parser.add_argument("--out", type=Path, required=True, help="Dedicated results directory")
    parser.add_argument("--godot", default=shutil.which("godot4") or shutil.which("godot")
                        or r"C:\Program Files\Godot\Godot.exe")
    parser.add_argument("--workers", type=int, choices=range(1, 4), default=1)
    parser.add_argument("--minutes", type=int, choices=range(1, 61), metavar="1..60", default=10)
    parser.add_argument("--seconds", type=int, choices=range(5, 121), metavar="5..120", default=60)
    parser.add_argument("--boards", type=selection(range(1, 31), int))
    parser.add_argument("--seeds", type=selection(range(1, 2**31), int))
    parser.add_argument("--slots", type=selection(range(1, 22), int))
    parser.add_argument("--styles", type=selection(STYLES))
    parser.add_argument("--characters", type=selection(CHARACTERS))
    parser.add_argument("--modes", type=selection(MODES))
    parser.add_argument("--trace", action="store_true", help="Record motion in a separate --out (max 24 trials)")
    args = parser.parse_args()
    if args.plan in ("pilot", "parity", "route") and any((args.boards, args.seeds, args.slots, args.styles,
                                                args.characters, args.modes)):
        parser.error("Use matrix or contrasts for custom selections.")
    if args.seeds and len(args.seeds) > 16:
        parser.error("Select up to 16 seeds per invocation.")
    if args.trace and len(schedule(args)) > 24:
        parser.error("Narrow the selection to at most 24 trials when recording.")
    args.out = args.out.resolve()
    args.godot = Path(shutil.which(args.godot) or args.godot).resolve()
    if not args.godot.is_file():
        parser.error("Godot not found. Specify --godot.")
    return args


def schedule(args):
    def job(board, style, character, mode, slot, seed, full=False, attempt=3):
        result = dict(zip(FIELDS, (board, style, character, mode, slot, seed, args.seconds, full, attempt)))
        if args.trace:
            result["trace"] = True
        return result

    if args.plan == "parity":
        # Board 10 also exercises a moving bumper, a drain, a transfer and a Special.
        return [job(board, "bro", "sonic", "stock", 1, 18, full, attempt)
                for board, attempt in ((1, 0), (10, 3)) for full in (False, True)]
    if args.plan == "route":
        # A third seed tests the proposed order at each slot's actual target.
        return [job(board, "bro", character, "stock", slot, 42)
                for slot, board in enumerate(demo_order(), 1) for character in CHARACTERS]
    seeds = args.seeds or [18, 1234]
    if args.plan == "pilot":
        return [job(board, STYLES[i], tuple(CHARACTERS)[i % 3], MODES[i], [1, 21][i % 2], seed)
                for seed in seeds for i, board in enumerate((1, 4, 11, 30))]
    contrasts = args.plan == "contrasts"
    # Visit every Board before the next combination. Keep paired seeds close together.
    cases = itertools.product(args.styles or (["bro"] if contrasts else STYLES),
                              args.characters or CHARACTERS, args.slots or ([21] if contrasts else [1, 21]))
    return [job(board, style, character, mode, slot, seed)
            for style, character, slot in cases for board in args.boards or range(1, 31)
            for seed in seeds for mode in args.modes or (MODES[1:] if contrasts else ["stock"])]


def demo_order():
    article = json.loads(Path(__file__).with_name("study.json").read_text(encoding="utf-8"))
    route = [board for zone in article["zones"] for board in zone["boards"]]
    if len(route) != 21 or len(set(route)) != 21 or not set(route) <= set(range(1, 31)):
        raise ValueError("Expected 21 unique numbered Boards.")
    return route


def source_hash():
    patterns = (
        "project.godot", "data/*.tres", "data/acts/Authored/Board *.tres", "data/types/*.tres",
        "data/teams/sonic.tres", "data/characters/*.tres", "scripts/*.gd", "scripts/authored_act/*.gd",
        "scripts/act_editor/*.gd", "scripts/enemies/enemy_runtime.gd", "scripts/diagnostics/playtest_bro*.gd",
        "scripts/endless/*.gd", "scripts/prototype/zone_run.gd", "scripts/prototype/run_configuration.gd",
        "scripts/prototype/run_physics.gd", "scripts/prototype/run_plan.gd", "scripts/prototype/run_telemetry.gd",
        "scripts/prototype/goal_ring.gd", "scripts/prototype/budd*.gd", "scripts/prototype/spawn_transfer.gd",
        "scripts/prototype/ball_speed_telemetry.gd", "experiments/pinball_gauntlet/*.gd",
    )
    digest = hashlib.sha256()
    for pattern in patterns:
        for path in sorted(ROOT.glob(pattern)):
            digest.update(path.relative_to(ROOT).as_posix().encode() + b"\0")
            digest.update(hashlib.sha256(path.read_bytes()).digest())
    return digest.hexdigest()


def metadata(args):
    def git(*options):
        return subprocess.check_output(["git", *options], cwd=ROOT)

    path = args.out / "metadata.json"
    with args.godot.open("rb") as binary:
        engine = hashlib.sha256()
        for chunk in iter(lambda: binary.read(1 << 20), b""):
            engine.update(chunk)
    config = dict(source_sha256=source_hash(), godot_sha256=engine.hexdigest(),
                  seconds=args.seconds, hz=120, parity=args.plan == "parity", trace=args.trace,
                  route=demo_order() if args.plan == "route" else None)
    if path.exists():
        previous = json.loads(path.read_text(encoding="utf-8"))
        if any(previous.get(key) != value for key, value in config.items()):
            raise ValueError("Source, Godot, time limit, trace or parity setting changed. Choose a new --out.")
    else:
        if (args.out / "trials.jsonl").exists():
            raise ValueError("Cannot resume rows without metadata.")
        config.update(revision=git("rev-parse", "HEAD").decode().strip(),
                      diff_sha256=hashlib.sha256(git("diff", "--no-ext-diff", "HEAD", "--",
                                                      "scripts", "data", "project.godot")).hexdigest())
        path.write_text(json.dumps(config, indent=2) + "\n", encoding="utf-8")
    return config["source_sha256"]


def key(row):
    return tuple(row[name] for name in FIELDS)


def validate(row):
    won = row["outcome"] == "cleared"
    ready = row["target_at"] is not None
    spent = row["drains"] + row["retries"]
    limit = row["seconds"] * 120
    if not (row["outcome"] in ("cleared", "out", "limit")
            and (not row.get("trace") or row["recording"]["frames"])
            and row["type"] == CHARACTERS[row["character"]] and row["fingerprint"]
            and row["slot"] in range(1, 22) and row["target"] == 1000 + 500 * (row["slot"] - 1)
            and sum(row["categories"].values()) == row["score"]
            and ready == (row["score"] >= row["target"])
            and won == (row["goal_at"] is not None)
            and (not won or ready and 0 <= row["target_at"] <= row["goal_at"])
            and 0 < row["ticks"] <= limit and (row["outcome"] != "limit" or row["ticks"] == limit)
            and spent <= 3 and (row["outcome"] == "out") == (spent == 3)):
        raise ValueError(f"Inconsistent result for {key(row)}")
    if not (row["physics"]["scale_with_combo"] == (row["mode"] == "combo")
            and row["physics"]["gravity"] == (90 if row["mode"] == "gravity" else 100)
            and 1 <= row["peak"] <= 4 and sum(row["tiers"]) == row["free"]
            and 0 <= row["counter"] <= row["steering"] <= row["free"] <= row["ticks"]
            and row["left"] + row["right"] <= row["free"]
            and (row["mode"] != "coast" or row["steering"] == 0)
            and 0 <= row["side_shots"] <= row["shots"] and row["specials"] == row["actions"]["uses"]
            and min(row[k] for k in ("drains", "retries", "rings", "specials", "score")) >= 0):
        raise ValueError(f"Inconsistent controls or counters for {key(row)}")


def launch(args, worker, jobs, script="res://experiments/pinball_gauntlet/trials.gd"):
    base = args.out / "batches" / uuid.uuid4().hex
    manifest, output = base.with_suffix(".json"), base.with_suffix(".jsonl")
    manifest.write_text(json.dumps(jobs), encoding="utf-8")
    user = args.out / f"user-{worker}"
    user.mkdir(exist_ok=True)
    env = os.environ.copy()
    for name in ("APPDATA", "LOCALAPPDATA", "HOME", "XDG_DATA_HOME", "XDG_CONFIG_HOME",
                 "XDG_CACHE_HOME", "PINBALL_GAUNTLET_USER_DIR"):
        env[name] = str(user)
    command = [args.godot, "--headless", "--single-threaded-scene", "--fixed-fps", "120",
               "--path", ROOT, "-s", script,
               "--", manifest, output]
    if not any(job["full"] for job in jobs):
        command.insert(1, "--disable-render-loop")
    flags = 0
    if os.name == "nt":
        flags = subprocess.CREATE_NO_WINDOW | subprocess.BELOW_NORMAL_PRIORITY_CLASS
    with base.with_suffix(".log").open("wb") as log:
        process = subprocess.Popen(command, cwd=ROOT, env=env, creationflags=flags,
                                   stdout=log, stderr=subprocess.STDOUT)
    return process, jobs, output


def collect(process, jobs, output, interrupted):
    log = output.with_suffix(".log")
    if ((process.returncode and not interrupted)
            or re.search(rb"(?m)^(?:SCRIPT )?ERROR:", log.read_bytes())):
        raise ValueError(f"Godot failed. Check batches/{log.name}")
    raw = output.read_bytes() if output.exists() else b""
    if interrupted:
        raw = raw[:raw.rfind(b"\n") + 1]
    rows = [json.loads(line) for line in raw.splitlines()]
    if (len(rows) != len(jobs) and not interrupted) or list(map(key, rows)) != list(map(key, jobs[:len(rows)])):
        raise ValueError(f"Results do not match manifest. Check batches/{log.name}")
    for row in rows:
        validate(row)
    return rows


def run(args):
    (args.out / "batches").mkdir(parents=True, exist_ok=True)
    source = metadata(args)
    results = args.out / "trials.jsonl"
    completed = {}
    if results.exists():
        for line in results.read_bytes().splitlines():
            row = json.loads(line)
            validate(row)
            if key(row) in completed:
                raise ValueError("Duplicate trial in results.")
            completed[key(row)] = row
    plan = schedule(args)
    pending = [job for job in plan if key(job) not in completed]
    done = len(plan) - len(pending)
    print(f"{args.plan}: {done}/{len(plan)} already recorded", flush=True)
    deadline = time.monotonic() + 60 * args.minutes
    active = {}
    try:
        while pending or active:
            expired = time.monotonic() >= deadline
            for worker in range(args.workers):
                if worker in active:
                    process, jobs, output = active[worker]
                    interrupted = process.poll() is None
                    if interrupted:
                        if not expired:
                            continue
                        process.kill()
                        process.wait()
                    del active[worker]
                    rows = collect(process, jobs, output, interrupted)
                    if source_hash() != source:
                        raise ValueError("Source changed during play. Discarding this batch.")
                    with results.open("a", encoding="utf-8", newline="\n") as stream:
                        for row in rows:
                            stream.write(json.dumps(row, separators=(",", ":"), allow_nan=False) + "\n")
                            completed[key(row)] = row
                    done += len(rows)
                    print(f"{args.plan}: {done}/{len(plan)} recorded", flush=True)
                if pending and time.monotonic() < deadline:
                    active[worker] = launch(args, worker, pending[:BATCH])
                    del pending[:BATCH]
            if expired:
                break
            time.sleep(0.2)
    finally:
        for process, _, _ in active.values():
            if process.poll() is None:
                process.kill()
            process.wait()
    if done < len(plan):
        print("Time limit reached. Run the same command to resume.")
        return 3
    if args.plan == "parity":
        for first, second in zip(plan[::2], plan[1::2]):
            fast, full = completed[key(first)], completed[key(second)]
            differences = [field for field in fast if field not in ("full", "recording")
                           and fast[field] != full[field]]
            if differences:
                raise ValueError(f"Board {fast['board']} parity mismatch: {differences}")
            print(f"Board {int(fast['board'])}: headless and full Prototype measurements match.")
    return 0


if __name__ == "__main__":
    try:
        sys.exit(run(arguments()))
    except (OSError, ValueError, KeyError, subprocess.SubprocessError) as error:
        sys.exit(f"Stopped: {error}")
