"""Launch one isolated Godot process per continuous Felix Protocol run."""
import argparse
import ctypes
import hashlib
import itertools
import json
import os
from pathlib import Path
import re
import shutil
import signal
import subprocess
import sys
import time
import uuid

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]
PARAMETERS = {
    "seed": range(1, 2**31),
    "character": ("sonic", "tails", "knuckles"),
    "style": ("bro", "guard", "chase", "rush"),
    "personality": ("felix", "strategist", "survivor", "combo", "gambler", "random"),
    "course": ("demo", "shuffle"),
    "curve": ("stock", "open1500", "open2000", "open2500", "open3000"),
    "mode": ("stock", "c5", "c10", "c15", "c20", "fast", "flow"),
}
FIELDS = (*PARAMETERS, "seconds", "act_seconds", "full", "trace", "pilot")
MIB = 1024**2


def selection(options):
    def parse(value):
        items = [type(options[0])(field.strip()) for field in value.split(",")]
        if len(set(items)) != len(items) or any(item not in options for item in items):
            raise argparse.ArgumentTypeError(f"Unknown or repeated selection: {value}")
        return items
    return parse


def bounded(low, high):
    def parse(value):
        number = int(value)
        if not low <= number <= high:
            raise argparse.ArgumentTypeError(f"Expected {low}..{high}")
        return number
    return parse


def arguments():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--out", type=Path, required=True)
    parser.add_argument("--godot", default=shutil.which("godot4") or shutil.which("godot")
                        or r"C:\Program Files\Godot\Godot.exe")
    for name, options in PARAMETERS.items():
        plural = "personalities" if name == "personality" else name + "s"
        parser.add_argument("--" + plural, dest=name, type=selection(options),
                            default=[18 if name == "seed" else options[0]],
                            help="Comma-separated positive integers" if name == "seed" else ", ".join(options))
    for name, default, low, high in [
        ("workers", 1, 1, 3), ("minutes", 10, 1, 90), ("limit", 24, 1, 96),
        ("seconds", 2700, 5, 7200), ("act-seconds", 240, 5, 1800),
        ("reserve-mib", 1536, 1024, 65536), ("worker-mib", 2048, 256, 8192),
    ]:
        parser.add_argument("--" + name, type=bounded(low, high), default=default,
                            metavar=f"{low}..{high}", help=f"Default {default}")
    parser.add_argument("--full", action="store_true", help="Ordinary runtime assembly")
    parser.add_argument("--trace", action="store_true", help="Request recording")
    parser.add_argument("--pilot", action="store_true", help="Use the isolated 100-Buddy roster")
    parser.add_argument("--audit", action="store_true", help="Run the separate physics audit in its own --out")
    parser.add_argument("--check-parity", action="store_true",
                        help="Read existing matched full and accelerated runs only. Never starts Godot.")
    args = parser.parse_args()
    args.out = args.out.resolve()
    if not args.out.is_relative_to((ROOT / "test-results").resolve()) or args.out == ROOT / "test-results":
        parser.error("Use a dedicated directory below the project's ignored test-results folder.")
    args.godot = Path(shutil.which(args.godot) or args.godot).resolve()
    if not args.check_parity and not args.godot.is_file():
        parser.error("Godot not found. Specify --godot.")
    combinations = list(itertools.islice(itertools.product(*(getattr(args, k) for k in PARAMETERS)), 97))
    if len(combinations) > 96:
        parser.error("Select at most 96 runs per plan. Narrow your selections.")
    args.jobs = [dict(zip(FIELDS, (*values, args.seconds, args.act_seconds, args.full, args.trace, args.pilot)))
                 for values in combinations]
    return args


def key(row):
    identity = tuple(row[k] for k in FIELDS)
    return identity + (row["experiment"],) if "experiment" in row else identity


def validate_draft(slot, draft):
    hands, balance = draft["hands"], draft["rings_before"]
    if (draft["after_act"] != slot or draft["outcome"] not in ("picked", "kept") or not hands
            or balance < 0 or draft["used_after"] > draft["capacity_after"]):
        raise ValueError(f"Invalid decision after Act {slot}")
    for i, hand in enumerate(hands):
        balance -= hand["price"]
        if (hand["reroll"] != i or hand["balance"] != balance or balance < 0 or hand["price"] < 0
                or (i == 0) != (hand["price"] == 0)):
            raise ValueError(f"Invalid Ring balance after Act {slot}")
    pick = draft.get("pick")
    if (balance != draft["rings_after"] or (draft["outcome"] == "picked") != bool(pick)
            or pick and not any(o["id"] == pick["id"] and o["level"] == pick["level"]
                                for o in hands[-1]["offers"])):
        raise ValueError(f"Draft result did not match the final hand after Act {slot}")


def validate(row):
    if any(row[k] not in choices for k, choices in PARAMETERS.items()):
        raise ValueError("Invalid run settings")
    outcome, acts, order = row["outcome"], row["acts"], row["order"]
    if outcome not in ("victory", "defeat", "timeout", "stall"):
        raise ValueError(f"Unexpected run status {outcome}")
    if (len(order) != 21 or len(set(order)) != 21 or not set(order) <= set(range(1, 31))
            or len(row["targets"]) != 21 or not 1 <= len(acts) <= 21):
        raise ValueError("Invalid course order or Act count")
    if row["course"] == "demo":
        study = json.loads((HERE.parent / "study.json").read_bytes())
        if order != [board for zone in study["zones"] for board in zone["boards"]]:
            raise ValueError("Run differs from the original demo order")
    if (row["roster"] != (100 if row["pilot"] else 52)
            or sum(a["score"] for a in acts) != row["score"]
            or sum(a["ticks"] for a in acts) != row["ticks"]
            or row["ticks"] > 120 * row["seconds"]
            or acts[0]["build"] or acts[0]["bank_start"] != 0
            or acts[-1]["bank"] != row["bank"]):
        raise ValueError("Invalid roster, total score, clock or initial inventory")
    if (outcome == "victory") != (len(acts) == 21 and acts[-1]["cleared"]):
        raise ValueError("Inconsistent victory")
    if (outcome == "defeat") != (acts[-1]["remaining"] == 0):
        raise ValueError("Defeat requires exhausting the Ball supply")
    if len(row["drafts"]) != len(acts) - 1:
        raise ValueError("Expected one draft per Act transition")
    for slot, draft in enumerate(row["drafts"], 1):
        validate_draft(slot, draft)
        previous, following = acts[slot - 1], acts[slot]
        if (previous["build"] != draft["before"] or following["build"] != draft["after"]
                or previous["bank"] != draft["rings_before"] or following["bank_start"] != draft["rings_after"]
                or previous["bank_start"] + draft["deposited"] != draft["rings_before"]):
            raise ValueError(f"Broken inventory or Ring history at draft {slot}")
    for slot, act in enumerate(acts, 1):
        if (act["slot"] != slot or act["board"] != order[slot - 1]
                or act["score"] != sum(act["categories"].values())
                or act["target"] != row["targets"][slot - 1]
                or act["seconds"] < 0 or act["score"] < 0 or act["target"] <= 0
                or (slot < len(acts) and not act["cleared"])
                or act["cleared"] != (act["goal_at"] is not None)
                or (act["target_at"] is not None) != (act["score"] >= act["target"])
                or act["cleared"] and not (act["target_at"] is not None
                                          and 0 <= act["target_at"] <= act["goal_at"])):
            raise ValueError(f"Invalid evidence for Act {slot}")
        if (not 0 <= act["steering"] <= act["free"] <= act["ticks"]
                or sum(act["tiers"]) != act["free"] or act["specials"] != act["actions"]["uses"]
                or min(act["drains"], act["retries"], act["refunds"], act["remaining"], act["shots"]) < 0
                or act["starting_balls"] + act["refunds"] + sum(act["rescues"].values())
                != act["remaining"] + act["drains"] + act["retries"]):
            raise ValueError(f"Invalid controller or Ball counters for Act {slot}")
        if row["trace"]:
            trace = act["recording"]
            frames = trace["frames"]
            if (not frames or any(len(f) != 13 + 2 * len(trace["pads"]) for f in frames)
                    or frames[0][0] != 0 or frames[-1][0] != act["ticks"] or frames[-1][3] != act["score"]
                    or frames[-1][11:13] != [act["shots"], act["specials"]]):
                raise ValueError(f"Incomplete motion recording for Act {slot}")


def read_runs(path):
    seen = set()
    with path.open(encoding="utf-8") as file:
        for line in file:
            row = json.loads(line)
            validate(row)
            if key(row) in seen:
                raise ValueError("Duplicate run in existing results")
            seen.add(key(row))
            yield row


def differences(a, b, path="run"):
    """Show precise field locations without dumping complete traces."""
    if a == b:
        return
    if isinstance(a, dict) and isinstance(b, dict):
        for name in sorted(a.keys() | b.keys()):
            if name in a and name in b:
                yield from differences(a[name], b[name], f"{path}.{name}")
            else:
                yield f"{path}.{name} missing from {'ordinary' if name in a else 'accelerated'}"
    elif isinstance(a, list) and isinstance(b, list):
        if len(a) != len(b):
            yield f"{path} lengths {len(a)} vs {len(b)}"
        for i, (x, y) in enumerate(zip(a, b)):
            yield from differences(x, y, f"{path}[{i}]")
    else:
        yield f"{path} {a!r} vs {b!r}"


def check_parity(directory):
    meta = json.loads((directory / "metadata.json").read_bytes())
    print(f"Recorded source {meta['source_sha256']}, engine {meta['godot_sha256']}")
    if source_hash() != meta["source_sha256"] or (meta.get("audit") and audit_hash() != meta["audit_sha256"]):
        print("Current source differs. Checking historical pairs only.")
    ordinary = {}
    pairs = failed = 0
    path = directory / "runs.jsonl"
    for row in read_runs(path):
        if row["full"]:
            ordinary[key(dict(row, full=False))] = row
    for fast in read_runs(path):
        full = ordinary.pop(key(fast), None)
        if full is None:
            continue
        pairs += 1
        print(f"Pair {key(fast)}: {len(fast['acts'])} Acts, {len(fast['drafts'])} drafts, "
              f"{fast['ticks']} ticks, {fast['outcome']}")
        for result in (fast, full):
            del result["full"], result["max_nodes"]
        if fast != full:
            failed += 1
            for detail in itertools.islice(differences(fast, full), 8):
                print("  accelerated vs ordinary:", detail)
    if not pairs or failed or ordinary:
        raise ValueError(f"{failed}/{pairs} pairs differed and {len(ordinary)} ordinary runs lacked a match")
    print(f"Exact pairs: {pairs}. Only assembly flag and node count excluded.")
    return 0


def source_hash():
    patterns = (
        "project.godot", "data/*.tres", "data/acts/Authored/Board *.tres", "data/types/*.tres",
        "data/teams/sonic.tres", "data/characters/*.tres", "scripts/*.gd", "scripts/authored_act/*.gd",
        "scripts/act_editor/*.gd", "scripts/enemies/*.gd", "scripts/diagnostics/playtest_bro*.gd",
        "scripts/endless/*.gd", "scripts/prototype/zone_run.gd", "scripts/prototype/run_configuration.gd",
        "scripts/prototype/run_physics.gd", "scripts/prototype/run_plan.gd", "scripts/prototype/run_telemetry.gd",
        "scripts/prototype/goal_ring.gd", "scripts/prototype/buddies.gd", "scripts/prototype/buddy_catalog.gd",
        "scripts/prototype/buddy_pilot.gd", "docs/buddy_100_candidates.json", "assets/ui/buddies/pilot/sources.json",
        "scripts/prototype/buddy_course.gd", "scripts/prototype/spawn_transfer.gd",
        "scripts/prototype/ball_speed_telemetry.gd", "experiments/pinball_gauntlet/*.gd",
        "experiments/pinball_gauntlet/study.json", "experiments/pinball_gauntlet/felix/*.gd",
    )
    digest = hashlib.sha256()
    for pattern in patterns:
        for path in sorted(ROOT.glob(pattern)):
            digest.update(path.relative_to(ROOT).as_posix().encode() + b"\0")
            digest.update(hashlib.sha256(path.read_bytes()).digest())
    return digest.hexdigest()


def audit_hash():
    folder = HERE / "audit"
    if not (folder / "audit.gd").is_file():
        raise ValueError("Missing audit/audit.gd")
    digest = hashlib.sha256()
    for path in sorted(folder.glob("*.gd")):
        digest.update(path.name.encode() + b"\0")
        digest.update(hashlib.sha256(path.read_bytes()).digest())
    return digest.hexdigest()


def metadata(args):
    engine = hashlib.sha256()
    with args.godot.open("rb") as binary:
        for chunk in iter(lambda: binary.read(1 << 20), b""):
            engine.update(chunk)
    config = dict(source_sha256=source_hash(), godot_sha256=engine.hexdigest(), hz=120)
    if getattr(args, "extension", None):
        config.update(args.extension)
    if args.audit:
        config.update(audit=True, audit_sha256=audit_hash())
    path = args.out / "metadata.json"
    if path.exists():
        previous = json.loads(path.read_bytes())
        if previous.get("worker") != config.get("worker"):
            raise ValueError("Use a separate --out directory for each experiment worker.")
        if previous.get("audit", False) != args.audit:
            raise ValueError("Use separate --out directories for audit and ordinary runs.")
        if any(previous.get(k) != v for k, v in config.items()):
            raise ValueError("Source or Godot changed. Choose a new --out.")
    else:
        if (args.out / "runs.jsonl").exists():
            raise ValueError("Cannot resume without metadata.")
        config["revision"] = subprocess.check_output(["git", "rev-parse", "HEAD"], cwd=ROOT).decode().strip()
        path.write_text(json.dumps(config, indent=2) + "\n", encoding="utf-8")
    return config["source_sha256"], config.get("audit_sha256")


class MemoryStatus(ctypes.Structure):
    """MEMORYSTATUSEX layout used by GlobalMemoryStatusEx."""
    _fields_ = [("length", ctypes.c_uint32), ("load", ctypes.c_uint32), ("total", ctypes.c_uint64),
                ("available", ctypes.c_uint64), ("unused", ctypes.c_uint64 * 5)]


class ProcessMemory(ctypes.Structure):
    """PROCESS_MEMORY_COUNTERS layout used by GetProcessMemoryInfo."""
    _fields_ = [("size", ctypes.c_uint32), ("faults", ctypes.c_uint32), ("peak", ctypes.c_size_t),
                ("current", ctypes.c_size_t), ("unused", ctypes.c_size_t * 6)]


def memory(process=None):
    """Available system RAM and live worker resident memory, both in MiB."""
    if os.name == "nt":
        status = MemoryStatus(ctypes.sizeof(MemoryStatus))
        if not ctypes.windll.kernel32.GlobalMemoryStatusEx(ctypes.byref(status)):
            raise ctypes.WinError()
        used = 0
        if process:
            info = ProcessMemory(ctypes.sizeof(ProcessMemory))
            if not ctypes.windll.psapi.GetProcessMemoryInfo(ctypes.c_void_p(int(process._handle)),
                                                            ctypes.byref(info), info.size):
                if process.poll() is None:
                    raise ctypes.WinError()
            used = info.current // MIB
        return status.available // MIB, used
    def mib(path, name):
        return int(next(line.split()[1] for line in Path(path).read_text().splitlines()
                        if line.startswith(name))) // 1024
    free = mib("/proc/meminfo", "MemAvailable:")
    try:
        return free, mib(f"/proc/{process.pid}/status", "VmRSS:") if process else 0
    except (FileNotFoundError, StopIteration):
        if process.poll() is None:
            raise
        return free, 0


def launch(args, job):
    folder = args.out / "batches" / uuid.uuid4().hex
    user = folder / "user"
    user.mkdir(parents=True)
    manifest, output = folder / "job.json", folder / "result.json"
    manifest.write_text(json.dumps(job), encoding="utf-8")
    env = os.environ.copy()
    env.pop("SSR_BUDDY_PILOT", None)
    if job["pilot"]:
        env["SSR_BUDDY_PILOT"] = str(user)
    for name in ("APPDATA", "LOCALAPPDATA", "HOME", "XDG_DATA_HOME", "XDG_CONFIG_HOME",
                 "XDG_CACHE_HOME", "PINBALL_GAUNTLET_USER_DIR"):
        env[name] = str(user)
    script = "audit/audit.gd" if args.audit else "play.gd"
    worker = getattr(args, "worker", "res://experiments/pinball_gauntlet/felix/" + script)
    command = [args.godot, "--headless", "--disable-render-loop", "--single-threaded-scene",
               "--fixed-fps", "120", "--path", ROOT, "-s", worker,
               "--", manifest, output]
    flags = 0
    if os.name == "nt":
        flags = subprocess.CREATE_NO_WINDOW | subprocess.BELOW_NORMAL_PRIORITY_CLASS
    with (folder / "godot.log").open("wb") as log:
        process = subprocess.Popen(command, cwd=ROOT, env=env, creationflags=flags,
                                   stdout=log, stderr=subprocess.STDOUT)
    return process, folder


def append(path, record):
    line = json.dumps(record, separators=(",", ":"), allow_nan=False)
    with path.open("a", encoding="utf-8", newline="\n") as stream:
        stream.write(line + "\n")
        stream.flush()
        os.fsync(stream.fileno())


def worker_log(folder):
    with (folder / "godot.log").open("rb") as stream:
        return stream.read(4 * MIB + 1)


def collect(folder, job, process, source):
    result = folder / "result.json"
    row = json.loads(result.read_bytes()) if result.is_file() and result.stat().st_size else {}
    if row.get("outcome") in ("loading_error", "infra_error"):
        raise ValueError(row["outcome"])
    log = worker_log(folder)
    if process.returncode or len(log) > 4 * MIB or re.search(rb"(?m)^(?:SCRIPT )?ERROR:", log):
        raise ValueError("Godot exited abnormally or logged errors")
    normal, audit = source
    if key(row) != key(job) or source_hash() != normal or (audit and audit_hash() != audit):
        raise ValueError("Manifest or source mismatch")
    validate(row)
    return row


def run(args):
    if args.check_parity:
        return check_parity(args.out)
    args.out.mkdir(parents=True, exist_ok=True)
    with (args.out / ".writer").open("a+b") as lock:
        try:
            if os.name == "nt":
                import msvcrt
                msvcrt.locking(lock.fileno(), msvcrt.LK_NBLCK, 1)
            else:
                import fcntl
                fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
        except OSError as error:
            raise ValueError(f"Cannot acquire the single-writer lock for {args.out}") from error
        return execute(args)


def execute(args):
    source = metadata(args)
    results = args.out / "runs.jsonl"
    events = args.out / "events.jsonl"
    completed = {key(row) for row in read_runs(results)} if results.exists() else set()
    # Calibrate with a single process before opening another, even if a higher
    # ceiling was requested. Ordinary assembly has its own memory profile.
    peak = 0
    if events.exists():
        with events.open(encoding="utf-8") as file:
            for line in file:
                event = json.loads(line)
                if event["job"]["full"] == args.full and key(event["job"]) in completed:
                    peak = max(peak, event["peak_mib"])
    pending = [job for job in args.jobs if key(job) not in completed]
    total, done = len(args.jobs), len(args.jobs) - len(pending)
    print(f"{done}/{total} recorded. Available RAM {memory()[0]} MiB.", flush=True)
    pending = pending[:args.limit]
    deadline = time.monotonic() + 60 * args.minutes
    active = {}
    reason = "interrupted"
    # Defer Ctrl+C until the next polling boundary so a newly started worker
    # is registered for cleanup and a checkpoint write finishes intact.
    interrupted = False

    def request_stop(_signal, _frame):
        nonlocal interrupted
        interrupted = True

    previous_handler = signal.signal(signal.SIGINT, request_stop)
    try:
        while pending or active:
            if interrupted:
                raise KeyboardInterrupt
            available, _ = memory()
            for process in list(active):
                job, folder, event = active[process]
                if process.poll() is None:
                    log = worker_log(folder)
                    if len(log) > 4 * MIB or b"SCRIPT ERROR:" in log:
                        reason = "infra_error"
                        raise ValueError(f"Godot script error or excessive output. Inspect {folder}")
                    _, used = memory(process)
                    event["peak_mib"] = max(event["peak_mib"], used)
                    event["last_mib"] = used
                    if time.time() - event["start"] >= 5:
                        event.setdefault("mib_after_5s", used)
                    event["min_available_mib"] = min(event["min_available_mib"], available)
                    if used > args.worker_mib:
                        reason = "worker_memory_limit"
                        raise ValueError(f"Worker exceeded {args.worker_mib} MiB")
                    continue
                del active[process]
                event["wall_seconds"] = round(time.time() - event["start"], 2)
                try:
                    row = collect(folder, job, process, source)
                    if getattr(args, "verify", None):
                        args.verify(row, job)
                    append(results, row)
                except (KeyError, OSError, TypeError, ValueError) as error:
                    status = "loading_error" if str(error) == "loading_error" else "infra_error"
                    append(events, dict(event, status=status, error=str(error)))
                    raise ValueError(f"{error}. Inspect {folder}") from error
                done += 1
                peak = max(peak, event["peak_mib"])
                append(events, dict(event, status=row["outcome"]))
                print(f"{done}/{total} {row['outcome']} after {len(row['acts'])} Acts, "
                      f"{event['wall_seconds']}s, peak {event['peak_mib']} MiB", flush=True)
            if not active and not pending:
                break
            if time.monotonic() >= deadline:
                reason = "wall_timeout"
                break
            if available < args.reserve_mib:
                reason = "system_memory_limit"
                raise ValueError(f"Only {available} MiB available. RAM floor reached.")
            # Leave room for existing workers still growing to their expected
            # peak plus one additional process, with a 25% allowance.
            expected = peak * 1.25
            growth = sum(max(0, expected - e["last_mib"]) for _, _, e in active.values())
            room = not active or (peak > 0 and available >= args.reserve_mib + expected + growth)
            if pending and not interrupted and room and len(active) < args.workers:
                job = pending.pop(0)
                process, folder = launch(args, job)
                event = dict(job=job, batch=folder.name, start=time.time(), peak_mib=0, min_available_mib=available)
                active[process] = job, folder, event
                print(f"Starting {key(job)} in {folder.name}", flush=True)
            time.sleep(0.5)
    finally:
        for process in active:
            if process.poll() is None:
                process.kill()
            process.wait()
        signal.signal(signal.SIGINT, previous_handler)
        for _, _, event in active.values():
            append(events, dict(event, status=reason))
    if done < total:
        print("Budget reached. Repeat the command to resume missing runs.")
        return 3
    return 0


if __name__ == "__main__":
    try:
        sys.exit(run(arguments()))
    except KeyboardInterrupt:
        sys.exit("Interrupted. Verified runs retained.")
    except (OSError, ValueError, KeyError, TypeError, subprocess.SubprocessError) as error:
        sys.exit(f"Stopped: {error}")
